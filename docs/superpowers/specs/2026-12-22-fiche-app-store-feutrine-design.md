# Fiche App Store en feutrine (iPhone et Mac)

Validé par Antoine le 22 décembre 2026 sur maquettes : « Go pour les deux fiches avec l'icône orange ».
Maquettes et sources HTML : [assets/2026-12-22-fiche-feutrine](assets/2026-12-22-fiche-feutrine/).
Les sources citent des images intermédiaires qui ne sont pas gardées (captures, goutte détourée
devenue `src/marketing/assets/drop.png`) : elles servent de référence pour les cotes, les couleurs
et le filtre de feutrine, pas de code à lancer tel quel.

## 1. But

Remplacer le fond noir de la fiche par le style des cartes « Feutrine »
([spec des cartes](2026-12-22-cartes-feutrine-ecran-essentiel-design.md)) et mettre à jour les textes,
qui ne parlent que du Mac.

## 2. Quand

- **Icône : faite** (`node src/marketing/render-icons.cjs`). Orange `#f79a63` sur iPhone et Mac ;
  versions sombre et teintée sur iPhone ; Nuit, Lagon, Ambre et Corail du pack Soutien sur leur
  propre ciel de feutrine.
- **Captures :** après le lot de correctifs, les cartes et l'écran Essentiel, car Aujourd'hui et la
  feuille Série changent.

## 3. Éléments communs

- Une mer de feutrine continue d'une image à l'autre : l'abscisse des vagues dépend du rang de l'image.
- Un ciel par image, dans cet ordre : orange `#f79a63`, jaune `#ffcf5c`, menthe `#8fd3b6`, rose
  `#f9b9a6`, bleu `#a9dcf0`, nuit étoilée `#27306f`, puis jaune et orange pour les images 7 et 8.
- Titres en Bricolage Grotesque 800, sous-titres en Instrument Sans 600 : bleu nuit `#14255c` sur les
  ciels clairs, crème `#fbf3e1` sur la nuit. Polices du dépôt (`HydroBarBrand/Fonts`).
- Japonais et chinois : ces polices n'ont pas leurs caractères. Hiragino Sans et PingFang SC en
  graisse forte, avec les coupures de ligne actuelles.
- La goutte sur trois images iPhone (1, 2, 8) et trois images Mac (1, 2, 6). Elle ne cache jamais l'interface.
- La petite icône en tête de chaque image disparaît : l'App Store l'affiche déjà.
- Le contrôle de débordement de `render.cjs` reste actif sur les titres et les sous-titres.

## 4. iPhone, 8 images (1320 × 2868)

Mêmes sujets, même ordre et mêmes titres qu'aujourd'hui, avec des sous-titres plus courts.
L'image 6 (série) montre en plus la vraie carte « 7 jours réguliers », rendue par l'app.
L'image 8 (« Sans même ouvrir l'app ») reste dessinée, mais ses pourcentages doivent concorder.

## 5. Mac, 7 images (2880 × 1800)

Mêmes sujets et même ordre, avec « Gratuit. Sans abonnement. Sans compte. » en deuxième (§ 6). Les
ciels suivent l'ordre du § 3, donc l'image « Sur votre Mac. Et votre iPhone. », septième, prend la
nuit étoilée et « Des défis qui restent calmes » le jaune. Le bureau est dans un cadre de feutrine crème cousu de bleu : un cadre
noir fait penser à un iPad. L'image 7 montre un iPhone à côté du Mac, à la même heure que lui.

## 6. Prix

Décision d'Antoine, 22 décembre 2026 : l'app est gratuite dès la sortie, sur iPhone et sur Mac.
« Gratuit » figure donc sur les deux fiches : image iPhone 2, et une nouvelle image 2 sur le Mac.
Les images partent en ligne le jour J, avec le passage du prix à 0 € et la build où
`SupportPack.paidEraEnd` vaut J.

## 7. Textes de la fiche

- Une description par plateforme, dans les 9 langues. Celle de l'iPhone est à écrire.
- « Tout reste sur votre Mac » est à remplacer : avec la synchronisation, les données passent par
  le compte iCloud de la personne. HydroBar n'a ni serveur ni compte.
- À ajouter : boissons, objectif adaptatif, défis, jours de grâce, synchronisation iCloud.
- Relecture par une personne de langue maternelle avant l'envoi : voir la liste de publication.

## 8. Vérification

Rendu des 9 langues sans avertissement de débordement ; planche contact par langue relue à l'œil ;
lisibilité des titres à la taille d'une vignette de recherche ; raccord des vagues entre deux images.

## 9. Site et Raycast : à la sortie

Validé par Antoine le 22 décembre 2026 : le site et l'extension Raycast passent à l'icône orange au
moment de la sortie, pas avant. Fichiers : `src/website/assets/icon-512.png`, `icon-256.png`,
`favicon-64.png` et `src/raycast-hydrobar/assets/icon.png`, tirés de l'icône Mac. Le site est en
travaux dans une autre session : la prévenir avant d'y toucher.
