# Thème Feutrine — design

Date : 2026-12-24 · Branche : `aedhx/theme` (partie de `aedhx/assistant` eee60f7) · Version visée : V2.
Demande d'Antoine : « ok thème, construis-le. C'est un thème, on peut avoir soit glass soit feutrine. »
Maquette validée : `build/maquette/{jour,nuit}-{essentiel,complet}.png` (hors git ; `node build/maquette/rendre.cjs`).

## 1. Le réglage

- **Thème : Verre ou Feutrine.** Un seul choix, gratuit, propre à l'appareil (jamais synchronisé). Verre par défaut : personne ne change d'apparence en mettant à jour.
- Verre = l'app d'aujourd'hui, au pixel près, avec ses styles de cartes, ses fonds d'écran et ses couleurs d'anneau.
- Feutrine = fond, cartes, anneau, touches et boutons changent ensemble. Elle suit l'apparence du système : **jour** (clair) et **nuit** (sombre). Verre reste toujours sombre sur iPhone.
- Sous Feutrine, « Style des cartes » et « Fond d'écran » sont cachés (ils appartiennent au Verre) ; leurs valeurs sont gardées et reviennent avec le Verre. La **couleur de l'anneau** reste proposée : elle teinte le boudin et l'eau. L'icône reste proposée.
- Réglages › Apparence, en tête : deux vignettes au vrai rendu, « Verre » et « Feutrine », puis « Sur cet appareil seulement. La Feutrine suit le mode clair ou sombre. » Toucher une vignette change l'app aussitôt, page des Réglages comprise : même page, même place dans la page, saisie gardée. Sans cadenas.
- « Réduire la transparence » : la Feutrine est opaque, elle reste. Elle ne force plus « Plein ».

## 2. Où elle s'applique

- iPhone : Aujourd'hui, tableau de bord, journal, série, défis, recherche de « Comprendre » (Réglages) et phrase du formulaire, verre « Cul sec », détail d'un jour, éditeur du déclic, accueil.
- Mac : le popover entier (en-tête, Aujourd'hui, journal, formulaire et sa phrase, statistiques, un jour, éditeur du déclic), et lui seul. Il suit l'apparence du Mac.
- Restent comme aujourd'hui : la fenêtre des Réglages du Mac (toujours en Verre), les widgets, la montre, les notifications, les cartes à partager (déjà en feutrine, couleurs fixes), l'icône de la barre des menus.
- **Réglages de l'iPhone** : le formulaire du système, sans matière ni couture. Sous la Feutrine il prend seulement ses couleurs : fond sable et lignes papier le jour, deux bleus la nuit (§ 4). Pas d'orange : les textes du système s'y liraient mal. Sous le Verre, rien ne change.
- **Seuls écarts admis sous le Verre** : le titre « Pause » du formulaire de pause (« Mettre la série en pause » était tronqué) ; la ligne « Urgence médicale ? », montée à 4,5:1 ; aux tailles d'accessibilité, le bouton d'appel passe avant les mots dans toutes les alertes, pour rester entier au-dessus du clavier ; à ces mêmes tailles, le titre « Aujourd'hui » du journal rapetisse au lieu de se couper en deux, et dans le journal la quantité passe sous l'heure, « compte 27 cl » entier à la ligne ; à ces tailles toujours, dans la carte « Boissons » du tableau de bord, les chiffres passent sous le nom, qui n'est plus coupé.
- **Écarts admis sous le Verre, Mac** : le choix « Thème » dans Réglages › Général › Apparence ; la ligne « Urgence médicale ? », à 4,5:1 ; dans le détail d'un jour, « +25 cl · compte 20 cl » n'est plus coupé ; dans le bilan d'un défi, les trois boutons gardent leur texte entier et passent sur deux lignes quand la langue le demande (français, allemand, néerlandais), au lieu de « Reco… ».

## 3. La matière

- Une pièce = aplat + trame `FeltTile` en multiplication + bord à peine effiloché + ombre courte. La trame est à 0,45 sous les textes (plaques, touches, boutons, lignes), à 0,3 sur la grande carte, à 1 sur le fond.
- **Coutures, seulement ici** : bord de la grande carte, ce qu'il reste de l'anneau, une vague de l'eau, bouton principal, filet du pied de page. Aucune sur les touches, pastilles, plaques.
- Anneau : un rail cousu, un boudin qui le recouvre. Second tour : boudin plus foncé. Allure : un bouton jaune à quatre trous, à la place du trait.
- Eau : trois vagues découpées. Elle ondule, penche et suit les secousses comme en Verre. Bulles gardées.
- Fond : jour, ciel abricot et mer cousue en bas ; nuit, ciel bleu nuit, trois petites étoiles en haut (jamais sous un texte), même mer plus sombre.

- **Mac** : le ciel derrière tout, une seule grande carte cousue sous l'en-tête, des plaques miel, des touches, un bouton principal cousu. Ni mer ni étoiles sous un contenu qui défile, pas d'eau dans l'anneau. Le ciel déborde largement du contenu : une hauteur qui s'anime ne le découvre jamais. La carte passe sous une barre de défilement toujours visible, sa couture reste entière.
- **Hauteurs du popover** : mêmes marges et mêmes commandes qu'en Verre, au point. Un test compare cinq pages, journal rempli, et admet 1 pt : le système mesure parfois un champ de saisie avec 1 pt d'écart (environ une fois sur vingt, dans les deux thèmes).
- **Jour ou nuit, sur le Mac** : sous la Feutrine le popover prend l'apparence de l'app et la suit ; sans cela, il suivrait la barre des menus, sombre devant un fond d'écran sombre. En Verre, rien n'est fixé.
- Changer de thème popover ouvert garde la page, le jour ouvert et la saisie.

## 4. Couleurs

| Rôle | Jour | Nuit |
|---|---|---|
| ciel | F79A63 | 232B66 |
| carte | FBF3E1 | 19204F |
| texte | 14255C | FBF3E1 |
| texte secondaire (carte, plaque, touche) | 475385 | C3CDF0 |
| texte secondaire sur le ciel | 3A2A5E ou plus foncé | C3CDF0 |
| plaque et pastille | FFE3A1 | 28326C |
| touche | CBE6F1 | 28397F |
| bouton principal | 1C67D0, texte blanc | 1F6BD6, texte blanc |
| rail / couture du rail | D5E6EA / 7FB4CF | 2C3674 / 6F7FCF |
| trou de l'anneau | C3E2EE | 10163B |
| boudin (Océan) | 2982DC | 3F9FEE |
| vagues (Océan), du fond vers l'avant | 74C6EE, 2982DC, 1C67D0 | 5FB6EC, 2B80D8, 1C67D0 |
| pourcentage au-dessus de l'eau et sur la vague du fond | 14255C | FBF3E1, liseré 10163B |
| pourcentage sur les deux vagues de devant | FBF3E1, ou 14255C sur le miel et l'or | FBF3E1, liseré 10163B |
| miel (Ambre) : boudin, second tour | F5A623, C9760F | mêmes |
| miel : vagues, du fond vers l'avant | FFD98A, F9B53C, F2A221 | mêmes |
| or (Corail, objectif atteint) : boudin, second tour | F9C11B, CB8A0E | mêmes |
| or : vagues, du fond vers l'avant | FFE899, FFD044, F9C11B | mêmes |
| bord du boudin et couture de l'eau, miel et or | 8A4B08 | 8A4B08 |
| couture de la carte | F2A077 | 4C5AA8 |
| mer | 4AA9EA, 2B87E3, 1C67D0 | 2B57A8, 1F438C, 163370 |
| repère d'allure | FFCF5C | FFCF5C |
| Réglages : fond / lignes | EFE1C3 / FBF3E1 | 19204F / 28326C |

Objectif atteint : le boudin et l'eau passent au vert (feutrine verte dérivée de `goal`), la carte garde sa couleur. Boudin et eau changent dans la même image.
**Pourcentage.** De jour, l'eau le coupe en deux couleurs : marine au-dessus, puis marine ou crème sur l'eau, la couleur qui s'y lit le mieux. La nuit, un seul crème partout, cerné d'un fin liseré marine, comme un chiffre de feutre cousu.
**Miel et or** restent francs : assombris pour porter du crème, ils tournaient au brun et à l'olive. Le boudin est bordé de brun ; c'est ce bord qui tient les 3:1 sur la carte et le rail de jour.
Accents aujourd'hui en `waterLight` : 1C67D0 le jour, 8FD0F7 la nuit.
**Contraste vérifié par des tests** : ≥ 4,5 pour tout texte, ≥ 3 pour icônes, gros chiffres et repères, dans les deux apparences et pour les cinq couleurs d'anneau.

## 5. Règles

- Verre inchangé au pixel près : captures avant / après identiques.
- Le mouvement reste fluide : pas de matière recalculée à chaque image ; seules l'eau et la découpe du boudin bougent.
- « Augmenter le contraste » : la trame disparaît sous les textes, les coutures restent ; sans grain pour les fondre, les ombres de l'eau sont lisses, sans marches.
- **Mémoire** : les images de feutrine tiennent en 70 Mo au plus. Un seul grand anneau est gardé, celui de l'apparence et de la couleur en cours ; de l'autre apparence, seulement le fond et les pièces. App en arrière-plan : tout est rendu, et rien ne se prépare. Au retour, le fond et les pièces de l'autre apparence se préparent de nouveau.
- **Mémoire du Mac** : 10 Mo d'images au plus, popover ouvert. Le ciel est un carreau répété, la carte neuf morceaux : une autre hauteur ne redessine rien. La réserve est rendue après deux minutes popover fermé, quand le Mac manque de mémoire, et au retour au Verre. La vignette Feutrine des Réglages rend la sienne quand la carte disparaît ou que la fenêtre se ferme.
- **Clavier du Mac** : sous la Feutrine, le bouton visé porte un anneau à 3:1 au moins sur le ciel, la carte, la plaque et la touche, et sur le rouge d'une alerte (il y est blanc).
- Second tour du boudin seulement si l'arrivée dépasse 100 % : le ressort, qui dépasse un peu sa cible, n'y suffit pas.
- Aucun fichier de réglage existant n'est renommé ni réécrit.
- 9 langues pour chaque texte neuf (« Thème », « Verre », « Feutrine »).

## 6. Accueil

iPhone : le choix du thème sur la page « Votre écran », au-dessus d'Essentiel / Complet : deux touches d'une ligne, « Verre » (coché) et « Feutrine ». Pas de vignettes : l'écran entier prend le thème au toucher. Les miniatures d'Essentiel et de Complet baissent un peu sur un écran moins haut : la page tient sans défiler à partir de 390 × 844 ; plus petit (iPhone mini, SE), elle défilait déjà, et seuls les interrupteurs du bas demandent un geste. Pas d'étape en plus.
Mac : pas dans l'accueil, seulement dans Réglages › Général › Apparence : deux vignettes au vrai rendu du popover. « Style des cartes » se cache sous la Feutrine et garde sa valeur.
