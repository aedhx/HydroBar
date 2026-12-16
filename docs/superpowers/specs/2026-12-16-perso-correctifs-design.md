# HydroBar : correctifs de la personnalisation (après la recette du sous-projet 5)

Date : 16 décembre 2026. Branche : `aedhx/ios-sensations` (au-dessus de `c07c819`). Amende `docs/superpowers/specs/2026-12-15-personnalisation-design.md` (citée « spec perso »). Six points relevés par Antoine pendant la recette sur iPhone, tous décidés le 16 décembre ; les choix faits à la rédaction sont listés au § 9.

## 1. Carte « Ajouter une boisson oubliée » du Journal du jour

**Problème.** Dans `PastDrinkSection` (`HydroBariOS/DrinkSheetParts.swift`), le formulaire (`HydroBarUI/PastDrinkForm.swift`, corps iPhone) est posé dans sa propre vitre (`glassPane(.dark)`), elle-même dans la vitre du journal : une carte dans une carte, avec deux marges de 4 pt empilées. La date et l'heure (sélecteur compact, pastilles collées à droite) et le champ Quantité (collé à son libellé, à gauche) ne s'alignent pas ; sur l'iPhone d'Antoine, la pastille de l'heure et « Ajouter » touchent le bord droit.

**Décision.**
- **Une seule surface** : la vitre intérieure disparaît. Le formulaire repose sur un puits plat `Brand.inset` (blanc à 6 %, coins de 18 pt, ni liseré, ni ombre, ni matériau), le même que le panneau du mode Modifier et la gourde sur Aujourd'hui. Marge intérieure unique de 14 pt sur les quatre côtés.
- **Grille à deux colonnes** (`Grid`) : libellés à gauche (« Quand », « Quantité »), commandes à gauche de la seconde colonne. Les pastilles de date et d'heure (`DatePicker` compact, libellé masqué) et le champ de quantité commencent sur le même bord. La rangée des boissons (`DrinkChipRow`) reste au-dessus, sur toute la largeur (elle défile et s'efface déjà au bord droit). « Annuler » et « Ajouter » restent alignés à droite, sur la marge de 14 pt.
- **Grandes tailles** (`dynamicTypeSize >= .xxLarge`) : chaque libellé passe au-dessus de sa commande (une colonne), car les deux pastilles ne tiendraient plus à côté du libellé.

**Accessibilité.** Les libellés visibles sont masqués pour VoiceOver ; le sélecteur porte « Quand », le champ « Quantité » (déjà le cas).

**Mac.** Le corps Mac de `PastDrinkForm` (`#else`) ne change pas ; seul le corps iPhone et `PastDrinkSection` changent. Le détail d'un jour (`DayDetailSheet`) en profite aussi.

## 2. Réordonner les touches

**Problème.** Les touches ne se réordonnent pas (spec perso § 3.2, § 10) ; seul l'ajout à la fin et le retrait existent.

**Décision.**
- **Glisser-déposer** en mode Modifier : un appui maintenu sur une touche la soulève (l'appui long n'a pas d'autre rôle en mode Modifier, spec perso § 2.2) ; la déposer sur une autre touche la place à ce rang, les autres glissent d'un cran. La touche survolée porte un liseré bleu action. Un tic de sélection confirme. Le toucher simple ouvre toujours l'éditeur. La touche « + » n'accepte pas de dépôt.
- **Boutons** « Déplacer à gauche » et « Déplacer à droite » dans l'éditeur de touche (`PresetKeyEditor`), chacun désactivé en bout de liste. L'éditeur suit la touche déplacée (son titre « Touche n » change).
- **VoiceOver** : les mêmes deux actions sur chaque touche en mode Modifier (actions personnalisées), absentes en bout de liste.
- « Gauche » et « droite » suivent l'ordre des touches : sur deux rangées, « à droite » de la dernière touche du haut mène à la première du bas.

**Logique (Core, pure).** `QuickPresetStorage.movingKey(from:to:in:)` place la touche au rang voulu, borné aux extrémités, et rend `nil` si rien ne bouge ou si le rang de départ est invalide ; `canMoveKey(at:by:count:)` dit si une flèche est active. Les autres touches restent telles qu'écrites (boisson encore inconnue comprise), comme pour l'ajout et le retrait. Le jeton du glisser-déposer (`QuickPresetDrag`) porte le rang dans un texte préfixé : un texte d'une autre app déposé sur une touche est ignoré.

**Propagation (vérifiée).** L'ordre est celui du tableau JSON de la clé synchronisée `quickPresets` (`SyncedSettings`, type chaîne) : le setter `HydrationManager.quickPresets` réécrit les boutons des notifications (les 3 premières, `presetActionCount`) et le widget (`syncToAppGroup`, touches par défaut `widgetPresets(limit:)`) ; la synchro emporte la chaîne entière vers le Mac (popover, menu de la barre, raccourcis par rang ⌃⌥1…). Un widget configuré dont un champ est vide reprend la touche de l'app **au même rang** : après un déplacement, ce bouton suit le nouveau rang (comportement voulu, spec perso § 6.2).

## 3. En-tête du mode Modifier à toutes les tailles

**Problème.** Le titre « Modifier Aujourd'hui » se tronque en « Modifier A… » dès les grandes tailles. Aux tailles d'accessibilité, les lignes du panneau écrasent le nom du bloc sur deux lignes à côté de l'interrupteur et des flèches.

**Décision.**
- Titre du mode Modifier : **« Modifier »** (« Edit »), la date du jour reste en sous-titre, à toutes les tailles. Nouvelle clé `today.editTitle` (la clé `Edit` existe déjà pour le menu Mac, traduite « Édition »). Le bouton « Modifier Aujourd'hui » en bas de la vitre garde son libellé.
- Le bloc titre prend la priorité de mise en page sur les boutons latéraux.
- Aux tailles d'accessibilité, chaque ligne de `TodayEditPanel` passe sur deux étages : symbole et nom en entier sur la première, interrupteur puis flèches (à droite) sur la seconde. Le nom visible est masqué pour VoiceOver : l'interrupteur porte le nom.

## 4. Une pastille sur chaque touche

**Problème.** Une touche d'eau n'a pas de pastille, une touche typée en a une : la rangée paraît inégale (capture du 16 décembre : 0,35 L et 0,5 L nues, 0,4 L café et 0,25 L lait badgés).

**Décision.** Toutes les touches de l'écran Aujourd'hui portent `DrinkBadge` de leur boisson ; l'eau a sa goutte blanche sur le disque de la teinte eau assombrie. Même diamètre qu'aujourd'hui (18 pt, suit Dynamic Type). La réservation d'emplacement (`reservesBadgeRow`) disparaît : chaque touche a désormais la hauteur d'une touche typée, y compris dans une rangée d'eau seule (environ 14 pt de plus). Le widget et le popover Mac ne changent pas.

## 5. La plaque « Annuler » ne cache plus le journal

**Enquête.** La plaque n'est ni une surcouche ni un encart de zone sûre : elle occupe déjà son propre emplacement dans la `VStack` de la vitre (spec perso § 7, `TodayView.pane`). Quand elle apparaît, la zone qui défile rétrécit d'environ 56 pt **par le bas** sans que le contenu bouge (le décalage reste le même) : la ligne qui était en bas de l'écran est tranchée net par le bord du défilement, 6 pt au-dessus de la plaque, sans filet ni fondu. Elle paraît passer « derrière » la plaque (capture simulateur `-HBToday undo` identique à celle d'Antoine). De plus, la marge verticale de l'emplacement change sans animation (seule la plaque est animée) : la vitre saute.

**Décision.**
- **Garder le bas visible, seulement au bout du défilement.** Quand la plaque prend sa place, le contenu remonte de la même hauteur **uniquement si l'on était déjà au bout** (à 1 pt près) : la dernière ligne reste entière au-dessus de la plaque. Sinon rien ne bouge (l'anneau reste en place au moment d'un ajout) et la ligne du bas s'estompe dans le fondu de 14 pt comme tout contenu qui sort de l'écran. Quand la plaque s'en va, si le contenu dépasse la nouvelle fin, il redescend (`PaneScroll.offsetClampedToEnd`) avec la même courbe. « Au bout » se juge sur l'ancien contenu, la cible sur le nouveau : une ligne de journal qui apparaît avec la plaque (moins de trois prises) est suivie. Calculs purs `PaneScroll.offsetKeepingBottom` et `offsetClampedToEnd` (Core), appliqués par `ScrollPosition` et `onScrollGeometryChange` (iOS 18).
- **Animation commune.** L'ouverture de l'emplacement, le défilement compensé et la plaque suivent la même courbe (`Brand.uiCurve(0.3)`) ; avec « Réduire les animations », tout est instantané.
- **Bord propre.** Le bas de la zone qui défile s'efface sur 14 pt (masque en dégradé) : une ligne qui sort de l'écran pendant un défilement s'estompe au lieu d'être coupée net, au-dessus de la plaque comme de la barre de touches. Les 28 pt de marge basse du contenu gardent « Journal du jour (n) » et « Modifier Aujourd'hui » hors du fondu en fin de défilement.
- La plaque reste à sa place, entre le contenu et la rangée des touches.

**Debug.** `-HBToday undolate` propose la plaque 2 s après le lancement (sur la dernière prise), pour voir la compensation au simulateur.

## 6. « Autre boisson » visible sur « Maintenir pour ajouter »

**Problème.** Choisir une autre boisson que l'eau passe par l'appui long sur une touche (menu caché) ou par le mode Modifier ; Antoine ne l'a pas trouvé ergonomique.

**Décision.** Le bouton « Maintenir pour ajouter » gagne un **segment à droite** (environ 58 pt, suit Dynamic Type) séparé par un filet : la pastille `DrinkBadge` de la boisson du maintien et un chevron. Le toucher ouvre un menu système « Choisir la boisson » : les boissons visibles (eau comprise), plus la boisson actuelle si elle est masquée, cochée — exactement la liste du panneau du mode Modifier (logique partagée `TodayLayout.holdDrinkChoices`). Le choix écrit le réglage local `holdDrinkID` (vide pour l'eau) : le libellé devient « Maintenir pour ajouter · Thé », et le maintien ajoute du thé. Tic de sélection au changement.

- Le geste de maintien ne couvre plus que la zone du libellé : toucher le segment n'ajoute rien. Le segment est désactivé pendant un maintien.
- L'appui long sur une touche reste le raccourci ponctuel (une prise d'une autre boisson, sans changer le réglage).
- **VoiceOver** : deux éléments, « Maintenir pour ajouter · Thé » (bouton, inchangé) et « Choisir la boisson », valeur « Thé ».
- En mode Modifier, le bouton entier reste grisé et inactif, segment compris. Masquer le bloc « Maintenir pour ajouter » masque aussi le segment.

Pourquoi ce choix : c'est le plus simple qui réutilise l'existant (même réglage, même liste, menu système accessible), sans nouvelle feuille ni nouveau geste ; la pastille rend la boisson courante visible avant même de lire le libellé.

## 7. Tests

**Core (Swift Testing) :**
- Touches : déplacement au rang voulu (gauche, droite, loin), bornes aux extrémités, rang invalide ou immobile → `nil`, touche à la boisson inconnue gardée telle quelle, ordre conservé par l'encodage synchronisé, flèches désactivées en bout de liste, jeton de glisser-déposer (aller-retour, texte étranger ignoré).
- `PaneScroll` : remontée de la hauteur perdue, jamais au-delà de la fin, contenu court laissé tel quel, agrandissement et bruit ignorés, valeurs non finies ignorées.
- Boisson du maintien : liste avec la boisson masquée ajoutée à la fin, l'eau stockée en valeur vide.

**Visuel (simulateur iPhone 18 Pro) :** captures `-HBLog form` (taille normale et xxLarge), `-HBToday edit` (taille normale et accessibility-medium), Aujourd'hui avec et sans `-HBToday undolate`, `-HBToday editkey` (boutons de déplacement). Le glisser-déposer, VoiceOver et le menu du maintien vont dans la recette (`docs/TESTFLIGHT_IOS.md` § 11).

**Non-régression :** 687 tests au départ, tous verts ; gardes du Core, compilation iOS et App Store Mac, SwiftLint sans erreur ni nouvel avertissement.

## 8. Hors périmètre

- Réordonner les touches sur le Mac (popover ou Réglages) et dans Réglages › Hydratation de l'iPhone : le Mac **reçoit** l'ordre, il ne l'édite pas.
- Pastille d'eau dans le widget et le popover Mac.
- Animation de glissement des touches pendant le glisser-déposer (dépôt sur la touche cible, sans réorganisation en direct).
- Choisir la boisson du maintien sur le Mac (toujours l'eau).
- Annonce VoiceOver du nouveau rang après un déplacement.

## 9. Décisions prises à la rédaction

1. **Surface du formulaire** : un puits plat `Brand.inset` plutôt qu'aucun fond : il garde le formulaire groupé et distinct des lignes du journal sans former une seconde vitre.
2. **Grille** : commandes alignées à gauche de leur colonne (bord commun pour la date et la quantité) ; une colonne à partir de xxLarge.
3. **Glisser-déposer** par `draggable` / `dropDestination` sur un jeton texte, un seul enregistrement au dépôt (pas d'écriture synchronisée à chaque survol).
4. **Éditeur** : il garde le rang de sa touche dans son propre état, et valide la quantité en cours de saisie avant de déplacer.
5. **Titre « Modifier »** par une nouvelle clé `today.editTitle` (valeur anglaise « Edit » écrite dans le catalogue) : la clé `Edit` existante veut dire « Édition » (menu Mac).
6. **Plaque** : compensation du défilement plutôt qu'un emplacement réservé en permanence (56 pt perdus) ou une plaque en surcouche (le contenu passerait vraiment dessous) ; plus un fondu de 14 pt au bas du défilement.
7. **Sélecteur du maintien** : segment intégré au bouton plutôt qu'un bouton séparé ou une feuille ; il modifie le réglage durable `holdDrinkID`, comme le panneau du mode Modifier.
8. **Pastilles** : la rangée d'eau seule grandit un peu (hauteur d'une touche typée) ; accepté pour l'homogénéité demandée.
