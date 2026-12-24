# Paysage en feutrine : spécification

Date : 23 décembre 2026. Vision validée par Antoine le 22 (`docs/VISION_360.md` § 3), autonomie complète.
Version 2, après le coach et l'assistant, avant « À deux ».

## 1. L'idée
Chaque journée régulière (au moins la moitié de l'objectif) coud une pièce dans la scène du mois. À la fin du mois, la scène devient une carte à partager. Le mois suivant commence une autre scène.

## 2. Principes
- Rien ne se perd, rien ne s'achète, rien ne se débloque avec le pack Soutien.
- Aucun manque affiché : ni « 17 sur 31 », ni trou, ni pièce grise. Un jour manqué, une grâce ou une pause ne cousent rien et n'en disent rien.
- La scène est belle à tout moment : le ciel et le sol sont là dès le premier jour, les grandes formes viennent d'abord, les détails ensuite. Un mois à 6 pièces est une scène simple, pas une scène inachevée.
- Tout est calculé depuis le journal : rien à stocker ni à synchroniser. Une prise oubliée ajoutée après coup coud sa pièce ; une prise supprimée peut la retirer.
- Aucune notification.

## 3. Les scènes
- Quatre lieux : **montagne, rivière, mer, jardin**. Des lieux et non des saisons : la même app sert les deux hémisphères.
- Trois lumières : **matin, plein jour, soir étoilé**. Douze couples lieu et lumière, un par mois de l'année, sans deux mois de suite au même lieu.
- 31 pièces par lieu, dans un ordre fixe : la n-ième journée régulière du mois coud la n-ième pièce.
- Un ordre publié ne change plus jamais, sinon les mois passés changeraient d'image. Un test fige la liste des identifiants. Une scène nouvelle s'ajoute avec un mois de début.
- Les pièces ont un nom court, avec son article (« le voilier »). Au plus 60 noms différents pour les quatre lieux, 9 langues.
- La goutte de l'icône est dans chaque scène, dès la première pièce.

## 4. Fabrication
- Dessin en tracés, pas en images : trois lumières ne coûtent alors qu'une palette, et le poids de l'app ne bouge pas.
- Source : un fichier SVG par lieu dans `src/marketing/scenes/`, un groupe par pièce (identifiant, rang), une classe par rôle de couleur. Un script en tire un JSON embarqué dans l'app, et vérifie : 31 pièces, rangs uniques, rôles connus, tracés dans le cadre, moins de 60 Ko par lieu.
- Rendu par `FeltPiece` et `FeltStitch`, comme les cartes. L'écran montre une image calculée une fois par changement, à 1 080 de côté, une fois l'écran posé ; les vignettes en sont des réductions (31 ombres en direct coûteraient trop) ; seule la pièce du jour est dessinée en direct pendant son animation.
- Core, pur : `Landscape.scene(for month)`, `Landscape.state(month:history:today:calendar:)` → pièces cousues, pièce du jour, prochaine pièce. Le caractère régulier vient de `StreakEngine.isRegular`, jamais recalculé.

## 5. Où on le voit
**iPhone**
- **Feuille Série** : la scène du mois en haut. La première ouverture après une journée devenue régulière montre la pièce qui se pose et se coud (moins de deux secondes).
- **Tableau de bord** : carte « Votre paysage », au-dessus du bilan du mois ; un toucher ouvre la scène en grand, les mois passés par balayage, Partager.
- **Aujourd'hui** : un bloc « Paysage » (`TodayBlock`), petite bande de la scène avec « Nouvelle pièce : le voilier ». Montré en Complet, masqué en Essentiel, comme tout bloc ajouté après la création d'Essentiel.
- Sous la scène : « Aujourd'hui : le voilier. À coudre à la moitié de votre objectif. », puis « Demain : le phare. » une fois la journée régulière. La prochaine pièce est en pointillés.

**Mac** : la même carte dans les statistiques du popover, Partager et « Copier l'image ». Pas de fenêtre.

**Fin de mois** : à la première ouverture du mois suivant, la carte terminée s'affiche une fois, avec le fond et les boutons des jalons, après un éventuel jalon et jamais pendant une feuille. Seulement à partir de 5 pièces ; en dessous, rien n'est dit.

**Raison « Je veux juste voir ce que je bois »** : ni bloc sur Aujourd'hui, ni carte de fin de mois ; la carte du tableau de bord reste.

## 6. Carte à partager
1 080 × 1 350, mêmes polices et même signature que les autres cartes. Le mois en titre (« Décembre »), la scène, rien d'autre : ni quantité, ni pourcentage, ni nombre de jours manqués. Le mois en cours se partage aussi.

## 7. Accessibilité
- VoiceOver : « Paysage, décembre : la montagne le soir. 17 pièces. La dernière : le voilier. » Un seul élément, Partager à part. Le mois dit est grégorien, comme la scène, quel que soit le calendrier de l'appareil.
- « Réduire les animations » : la pièce apparaît en fondu.
- La pièce en pointillés garde un contraste de 3:1 sur les trois lumières, mesuré sur l'image à la taille affichée. En petit format (moins de 420 px, à deux pixels par point au plus), les pointillés ne se montrent pas.

## 8. Tests
- Mois de 28 à 31 jours, premier jour en milieu de mois, minuit, changement de fuseau, objectif modifié en cours de mois, prise ajoutée après coup ou supprimée.
- Ordre des pièces figé ; aucune paire de mois consécutifs au même lieu, décembre et janvier compris.
- Toutes les pièces nommées en 9 langues, 60 noms au plus.
- Géométrie : aucune pièce hors du cadre ni entièrement cachée par une suivante ; la goutte jamais recouverte.
- Rendus regardés à l'œil : 1, 6, 15, 22 et 31 pièces, quatre lieux, trois lumières.

## 9. Ordre de travail
1. Règles et calcul (Core). 2. Outil SVG vers JSON et rendu. 3. **Un seul lieu, la montagne**, montré à Antoine avant de dessiner les trois autres. 4. Écrans iPhone. 5. Mac. 6. Les trois autres lieux. 7. Fin de mois, partage, recette.

## 10. Hors périmètre
Widget « Paysage », version montre, scènes spéciales (fêtes, Journée de l'eau), choix de la scène par la personne. Le widget est le premier candidat pour la suite.
