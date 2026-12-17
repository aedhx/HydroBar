# Captures App Store (iPhone et Mac) — design

Date : 2026-12-17 · Branche : `aedhx/ios-sensations` · File produit : point 6.
Décisions d'Antoine : iPhone **et** mise à jour du Mac ; iPhone en **vraies
captures** du simulateur posées dans un gabarit ; pas de « preuve sociale »
(aucun avis avant la sortie, en inventer est interdit) mais un écran
« Gratuit. Sans abonnement. Sans compte. ».

## 1. But

Une fiche App Store commune (achat universel iPhone + Mac) qui montre l'app
telle qu'elle est (règle 2.3), dans les 9 langues de l'app, produite par une
commande, à refaire à chaque changement d'interface.

## 2. iPhone : six écrans

Format : **1320 × 2868** (iPhone 6,9 pouces, seul format exigé ; Apple réduit
pour les plus petits). L'app est iPhone seulement (`TARGETED_DEVICE_FAMILY = 1`) :
pas d'iPad.

| # | Fichier | Écran capturé | Titre (fr) | Sous-titre (fr) |
|---|---|---|---|---|
| 1 | `iphone_1_today` | Aujourd'hui : anneau d'eau, rangée des boissons | Buvez assez. Sans y penser. | Un geste pour ajouter. L'eau bouge avec votre iPhone. |
| 2 | `iphone_2_drinks` | Journal du jour, boissons variées | Tout ce que vous buvez compte. | Café, thé, soupe : chaque boisson avec sa part d'eau. |
| 3 | `iphone_3_adapt` | Aujourd'hui avec la plaque Chaleur | Un objectif qui suit votre journée. | Chaleur, sport : HydroBar vous propose d'ajuster, sans rien imposer. |
| 4 | `iphone_4_challenges` | Détail d'un défi en cours | Des défis qui restent calmes. | Une semaine sans soda, des jours réguliers… Cinq jours sur sept suffisent. |
| 5 | `iphone_5_dashboard` | Page du tableau de bord (un an de données) | Vos progrès, d'un coup d'œil. | Semaine, mois, année : vos habitudes et vos boissons. |
| 6 | `iphone_6_free` | Composition : capture iPhone + popover Mac | Gratuit. Sans abonnement. Sans compte. | Sur iPhone et sur Mac, synchronisé par iCloud. Vos données restent chez vous. |

Les titres et sous-titres des 9 langues vont dans `src/marketing/captions.json`
(clés ci-dessus sans préfixe de numéro) ; le français ci-dessus fait foi, les
autres langues sont traduites avec le même ton (vouvoiement en fr, U+202F avant
; : ? ! %).

Le widget n'a pas d'écran : il faut le poser à la main sur l'écran d'accueil du
simulateur, ce qu'aucun script ne fait. À ajouter plus tard si Antoine le veut.

## 3. iPhone : production

1. **Capture** — `src/marketing/capture-ios.sh` :
   - crée (une fois) un simulateur dédié « HydroBar Shots » (iPhone 18 Pro Max,
     1320 × 2868), le démarre, fige la barre d'état
     (`simctl status_bar override` : heure figée une fois par exécution, à l'heure du
     lancement, pour que le journal de démonstration reste plausible ; réseau
     plein, batterie pleine) ;
   - installe le build Debug simulateur (`build/dd-sim/…/HydroBar.app`,
     construit par le script s'il manque) ;
   - pour chaque langue et chaque écran : lance l'app avec
     `-AppleLanguages (xx) -AppleLocale xx_YY -hasCompletedOnboarding YES
     -HBSync off -HBDrinks demo|year` et les arguments de l'écran
     (`-HBScreen log`, `-HBBonus heat`, `-HBChallenge <id>:<jour>`,
     `-HBPage dashboard`, `-HBWaveEnergy 0.4` pour une eau vivante), attend que
     l'écran soit posé, capture en PNG dans `build/shots/ios/<langue>/<écran>.png`
     (hors git) ;
   - toute autorisation système (notifications, Santé) qui s'afficherait doit
     être évitée par les arguments de lancement ou `simctl privacy` ; une
     capture avec une alerte système est un échec.
2. **Composition** — `node src/marketing/render.cjs --ios` : un nouveau
   gabarit `template-ios.html` (même langage que les captures Mac : fond
   sombre, icône, titre et sous-titre en haut, puis l'iPhone dessiné en CSS —
   corps arrondi, liseré, île dynamique implicite dans la capture — avec la
   capture dedans, légèrement réduite) ; sortie JPEG qualité 95 dans
   `src/fastlane/screenshots_ios/<langue>/iphone_<n>_<écran>.jpg`. Le contrôle de
   débordement de texte existant s'applique aux titres.
3. **Écran 6** : le gabarit pose la capture `today` de la langue et le rendu du
   popover Mac de `template.html` (même langue) côte à côte.

Les valeurs de démonstration viennent du mode démo de l'app (`-HBDrinks`), donc
les unités suivent la langue comme dans l'app.

## 4. Mac : mise à jour des six écrans

`template.html` redessine le popover : il doit montrer l'interface actuelle.

- **Popover du jour** : ajouter la carte du défi sous l'anneau, comme dans l'app
  (`ChallengeCardMac` dans `MainContentView` ; textes du catalogue). Le popover
  réel du Mac n'a pas de rangée des boissons : elle n'existe que sur l'iPhone, et
  le popover n'en dessine donc pas.
- **Écran 5 « bottle »** remplacé par **« challenges »** : la carte Défis du
  popover avec un défi en cours. Titre fr « Des défis qui restent calmes. ».
- **Écran 6 « everywhere »** réécrit : le texte actuel « Partout sur votre Mac.
  Nulle part ailleurs. » et « vos données restent sur votre Mac » sont faux
  depuis l'iPhone et iCloud. Nouveau titre fr « Sur votre Mac. Et votre
  iPhone. », sous-titre « Widget, Centre de contrôle, Raccourcis et Siri. Synchro
  iCloud, sans compte ni pistage. ».
- **Écran 4 « stats »** : le haut du tableau de bord actuel (`StatisticsView`)
  sur 30 jours, avec le contrôle de période (7 j à 1 an) et le menu Filtres, les
  chiffres clés (moyenne, total, objectifs atteints), le graphique Volume et le
  Calendrier. Sous-titre fr : « De 7 jours à un an : moyenne, volume et
  calendrier. Filtrez par boisson ou par jour. » (U+202F avant « : »).
- Les fichiers Mac gardent leurs noms (`1_today.jpg` …), sauf `5_bottle.jpg` →
  `5_challenges.jpg`.

## 5. Contrôles

- `src/fastlane/check_metadata.py` (existant) passe ; s'il vérifie les captures,
  l'étendre aux fichiers `iphone_*` (dimensions 1320 × 2868).
- Chaque image est vérifiée à l'œil sur au moins fr-FR et en-US, et une langue
  à texte long (de-DE) ; les 9 langues × 12 images sont générées.
- `docs/PUBLICATION_MAC_APP_STORE.md` § 4 décrit les deux chaînes (iPhone et
  Mac) et la commande unique ; `src/marketing/README.md` aussi.

## 6. Hors périmètre

Envoi vers App Store Connect (manuel, par Antoine) ; vidéo d'aperçu ; widget ;
textes de la fiche (`metadata/*/description.txt`) — à revoir séparément pour
l'iPhone ; bouton « Noter HydroBar » (après publication).
