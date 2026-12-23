# HydroBar : cartes de partage en feutrine et écran « Essentiel »

Date : 22 décembre 2026. Branche : `aedhx/ios-integration`, après le lot de corrections de l'audit (`docs/superpowers/plans/2026-12-22-corrections-audit.md`).

Demande d'Antoine : les cartes de partage sont « hyper tristes et sobres » ; l'accueil doit montrer comment personnaliser Aujourd'hui, trop chargé par défaut. Il a choisi la direction A, « Feutrine ». « Essentiel » par défaut était recommandé avec la maquette ; il n'a pas donné d'avis contraire.

Maquettes : `assets/2026-12-22-cartes-feutrine.jpg`, `assets/2026-12-22-accueil-ecran.png`. Elles donnent l'intention ; ce texte prime en cas d'écart.

## 1. Les cartes

### 1.1 Matière
La goutte de l'icône est en feutrine : les cartes adoptent sa matière. Aplats de feutrine, coutures en pointillés sur les vagues, ombre courte sous chaque épaisseur. Pas de dégradé flou, pas de lueur.

### 1.2 Jalons
Format portrait 4:5, 1 080 × 1 350 px. De haut en bas : le ciel et un astre, le chiffre géant crème, sept vagues du bleu clair au bleu nuit, la goutte posée dans les vagues, le titre, la phrase du jalon et « HydroBar ».

| Jalon | Ciel | Astre | Motif |
|---|---|---|---|
| Premier anneau | rose `#f9b9a6` | aucun | un anneau cousu |
| 7 | orange `#f79a63` | soleil jaune | 7 |
| 30 | menthe `#8fd3b6` | lune crème | 30 |
| 100 | jaune `#ffcf5c` | soleil orange | 100 |
| 365 | nuit `#27306f` | lune et étoiles | 365 |

Le chiffre et le sourire de la goutte ne sont jamais masqués. Le titre et la phrase réutilisent les chaînes existantes ; sous un chiffre, « jours réguliers » est une clé nouvelle, sans le nombre. Le titre complet reste celui de VoiceOver et de l'aperçu de partage.

### 1.3 Vagues tirées des jours
Une vague par jour, les 7 derniers jours clos ou en cours, du plus ancien au plus récent. L'amplitude suit la part d'objectif atteinte, bornée entre 0 et 1. Un jour sans prise donne une vague presque plate, jamais un trou ni une couleur d'échec. Même entrée, même dessin : aucun hasard à l'exécution. Aucune quantité n'apparaît sur une carte de jalon.

La raison d'usage reste absente de l'image partagée (règle du 13 décembre, inchangée).

### 1.4 Bilan du mois
Fond jaune, nom du mois, calendrier de gouttes aligné sur le premier jour de semaine de l'utilisateur : orange quand l'objectif est atteint, bleue et remplie à la part atteinte sinon, claire et vide sans prise. Les jours à venir ne sont pas dessinés. En bas : moyenne par jour, « Objectif atteint X jours sur Y » (ligne absente si aucun jour n'est atteint), ligne des boissons, série si elle est affichée. « Meilleur jour » disparaît de la carte : il reste dans les statistiques.

La carte vaut pour l'iPhone et le Mac, avec les règles de partage actuelles de chacun (Mac : Partager et Copier l'image). L'aperçu affiché dans le tableau de bord est la même carte. Avec six semaines, les gouttes rapetissent : rien n'est rogné.

### 1.5 Fabrication
- La texture, la goutte détourée et les chiffres sont des images préparées par un script du dépôt, rangées dans un catalogue de `HydroBarUI` pour servir aux deux apps. Poids total visé : moins de 1,5 Mo.
- Vagues, astres, coutures, gouttes du calendrier et textes sont dessinés en SwiftUI, avec la texture par-dessus. Pas de filtre calculé en direct ni de shader : `ImageRenderer` doit rendre exactement l'écran.
- La géométrie (hauteur des vagues, niveaux, cases du calendrier) est une logique pure de `HydroBarCore`, testée.
- La goutte vient de l'icône actuelle. Si l'icône est redessinée, le script régénère l'image.

### 1.6 Félicitations
`MilestoneOverlay` montre la carte elle-même, qui entre avec un léger rebond, puis Partager et Fermer dessous. Avec « Réduire les animations » : fondu seul. Un glissé vers le bas la ferme comme « Fermer », sans fermer la feuille Série. La phrase de rappel de la raison d'usage reste à l'écran, hors de la carte.

**Bug corrigé :** le voile s'arrête au bord de la page et laisse le haut et le bas de l'écran visibles. Il est présenté au-dessus du pager, sur tout l'écran, zones de sécurité comprises.

**Retrouver une carte :** dans la feuille Série, toucher un médaillon acquis rouvre sa carte, avec Partager. Sans cela, une carte fermée est perdue. Un médaillon non acquis reste inerte. Rouvrir une carte ne marque rien et ne rejoue pas la gerbe. Les vagues montrent alors les 7 derniers jours du moment.

## 2. Écran Aujourd'hui

### 2.1 Deux dispositions
- **Essentiel** : anneau, légende, série, ligne du journal, touches, « Maintenir pour ajouter ». Masqués : boissons du jour, pastille du défi, plaques de bonus, aperçu du journal.
- **Complet** : tout, comme aujourd'hui.

Une valeur `todayLayout` vide continue de vouloir dire Complet : personne ne voit son écran changer à la mise à jour. Essentiel est écrit en toutes lettres.

Une valeur enregistrée est Essentiel seulement si elle cite les cinq blocs déplaçables connus à sa naissance (boissons du jour, série, défi, bonus, journal), liste figée. Un bloc ajouté plus tard et absent de la valeur la suit alors ; une disposition plus ancienne garde le bloc nouveau montré.

### 2.2 Nouvelle étape de l'accueil (iPhone seulement)
Quatrième sur six, après les touches et avant les rappels. Titre : « Votre écran Aujourd'hui ». Sous-titre : « Commencez simple. Tout se change ensuite avec « Modifier Aujourd'hui ». » L'étape tient sans défiler sur un écran de 402 × 874 points, en taille de texte normale.

- Deux choix avec un aperçu miniature. **Essentiel est coché d'avance** à la première installation. Si une disposition est déjà enregistrée, c'est elle qui est montrée.
- Dessous, les interrupteurs Série, Pastille du défi, Plaques de bonus et Aperçu du journal. Ils changent la miniature en direct. Une combinaison libre ne coche aucun des deux choix et se montre dans la miniature du dernier choisi.
- Quand les interrupteurs affichés sont tous dans l'état d'un des deux choix, il est repris en entier, boissons du jour comprises : tout allumer depuis Essentiel coche Complet. Jamais si l'ordre des blocs ou « Maintenir pour ajouter » ont été changés, ni au simple affichage d'une disposition enregistrée.
- L'interrupteur Série suit le réglage de la série : si la raison choisie masque la série, il n'est pas proposé.
- Rien n'est écrit avant « Terminé », comme pour la raison d'usage. Seule exception de l'accueil : l'interrupteur des rappels, écrit tout de suite, car il demande l'autorisation du système.

L'accueil du Mac garde ses cinq étapes.

### 2.3 Un bloc qu'on active réapparaît
Lancer un défi, ou allumer la suggestion de défi, réaffiche la pastille du défi ; activer l'objectif adaptatif réaffiche les plaques de bonus ; allumer « Afficher la série et les jalons » dans les réglages réaffiche la série. Seul le geste de l'utilisateur sur cet iPhone compte, pas une valeur reçue par iCloud. Masquer le bloc ensuite reste possible.

### 2.4 Mode Modifier
« Rétablir la disposition par défaut » laisse place à deux boutons, Essentiel et Complet. Celui qui est en vigueur est coché.

### 2.5 Une seule plaque à la fois, note de sécurité comprise
Quand « Doucement » ou « Objectif largement dépassé » est à l'écran, les plaques ponctuelles et les astuces attendent. Elles reviennent quand la note est fermée. La plaque « Annuler » garde sa place, au plus près du pouce. Cela amende la spec Boissons sous l'anneau § 4, qui laissait la note hors arbitrage.

## 3. Textes
Toutes les chaînes nouvelles en 9 langues, vouvoiement en français, U+202F avant ; : ? ! %. Les noms de mois et les nombres passent par les formats de la langue. Un titre long rétrécit ou passe à la ligne, il n'est jamais coupé.

## 4. Accessibilité
Une carte se lit d'un bloc : titre et phrase, ou mois, moyenne et jours atteints. Les deux dispositions s'annoncent avec leur contenu et l'état « sélectionné ». Aux tailles d'accessibilité, les deux choix passent l'un sous l'autre. L'image partagée ignore Dynamic Type.

## 5. Tests
- Core : amplitudes (0, 1, plus de 1, objectif nul, historique plus court que 7 jours), même entrée même sortie ; calendrier (mois de 28 à 31 jours, premier jour de semaine lundi ou dimanche, six semaines, jours à venir, changement d'heure).
- `TodayLayout` : vide = Complet, Essentiel aller-retour, combinaison libre, bloc réaffiché par un défi et par l'objectif adaptatif, rien par iCloud.
- Étapes : six sur iPhone, cinq sur Mac, `-HBOnboardingStep` compris.
- Arbitrage : une note de sécurité retient plaques et astuces.
- Rendu : chaque carte sort à 1 080 × 1 350, opaque.
- Recette : ajoutée à `docs/TESTFLIGHT_IOS.md`.

## 6. Hors périmètre
Partage de jalon sur Mac, vidéo ou carte animée, choix de la matière par l'utilisateur, format story 9:16, refonte de l'icône, app Watch. Les captures App Store 1 et 6 montrent Aujourd'hui et la série : à revoir après ce lot.
