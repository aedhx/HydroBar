# Visuels de HydroBar

Ce dossier génère :

- les **captures App Store**, 15 écrans × 9 langues : 7 Mac en 2880 × 1800 dans
  `src/fastlane/screenshots/<langue>/`, 8 iPhone en 1320 × 2868 dans
  `src/fastlane/screenshots_ios/<langue>/` (deux dossiers, deux envois : voir
  [PUBLICATION_MAC_APP_STORE.md](../../docs/PUBLICATION_MAC_APP_STORE.md) § 4) ;
- les **images du README** et l'**aperçu social GitHub** dans `Resources/v2/`, à la racine du dépôt.

```bash
cd src/marketing
npm install
npx playwright install chromium   # une seule fois
npm run screenshots               # captures App Store Mac (ou : node render.cjs --only fr-FR)
npm run store:ios                 # images App Store iPhone, d'un bout à l'autre (captures, rendu, contrôles)
npm run screenshots:ios           # le rendu iPhone seul (après capture-ios.sh)
npm run readme                    # images du README
node render-icons.cjs             # icônes iPhone, pack Soutien et Mac (icon.html)
node render-cards.cjs             # images des cartes de partage de l'app (felt.html), après une nouvelle icône
node render-theme-felt.cjs        # trame et bords du thème Feutrine (FeltFibres, FeltEdge*, FeltCrest), 600 Ko au plus
```

## Deux chaînes

```bash
# iPhone (simulateur « HydroBar Shots », build Debug), entre 11 h 25 et 23 h 30
src/marketing/store-ios.sh              # les deux étapes ; --only fr-FR,ja ; --force (hors fenêtre)
src/marketing/capture-ios.sh            # captures seules : --only, --screen <écran>, --force
node src/marketing/render.cjs --ios     # screenshots_ios/<langue>/iphone_<n>_<écran>.jpg, 1320 × 2868
                                        # --draft : dans build/verif/fiche/<langue>/ à la place
# Mac
node src/marketing/render.cjs           # <n>_<écran>.jpg, 2880 × 1800
                                        # --draft : dans build/verif/fiche/mac/<langue>/
```

Le script refuse de tourner hors de 11 h 25 – 23 h 30 (sauf `--force`), affiche 11:20 dans
la barre d'état de toutes les langues (simctl n'accepte qu'une date ISO UTC : le script
convertit 11:20 locale), écrit cette heure dans `build/shots/ios/clock.txt` (le repère
d'allure du popover de l'écran 2 la suit), et un passage partiel (`--only`, `--screen`)
laisse aux autres langues et écrans leur ancienne capture.

Avec `--force`, l'app part dans un fuseau où il est 13 h : le journal et l'allure se lisent
quand même à 11:20. Ce sont des images de travail : chaque capture laisse un témoin
`<écran>.forced`, et `render.cjs` refuse le rendu définitif des deux fiches (il faut `--draft`).

Les captures ne se font que sur « HydroBar Shots » : `-HBDrinks shots` et `year` y
remplacent l'objectif et les touches enregistrés.

Pourquoi cette fenêtre : la barre d'état affiche toujours 11:20 (même lecture en 12 h
et en 24 h), le journal du jour se place avant (`-HBDrinksAt 11:20` : dernière prise
25 min avant, première à 7 h 30) et, en Debug, l'app calcule aussi l'allure à 11:20
(`displayedNow` : repère de l'anneau, « Dans les temps », heure du formulaire de
boisson oubliée) ; le popover des écrans iPhone 2 suit la même heure (`clock.txt`).
À 11:20, 75 % se lit « Dans les temps » sur le téléphone comme sur le popover. Mais
l'app ne met rien dans le futur : avant 11 h 20, journal et allure retomberaient sur
l'heure réelle, d'où 11 h 25 ; près de minuit, le jour changerait pendant l'exécution
(une dizaine de minutes), d'où 23 h 30.

Toujours dans cet ordre : capture, puis `--ios`, puis Mac (dont les images 5 et 7 montrent
une capture de l'iPhone). Le popover est dessiné
par `popover.js` / `popover.css`, partagés par les deux gabarits (l'écran 2
iPhone l'affiche aussi) : après toute modification du popover, refaire les deux
rendus. Unités : onces en en-US, centilitres pour les langues européennes,
millilitres en pt-BR, ja et zh-Hans.

Les 15 écrans (l'ordre iPhone suit la fiche : les trois premiers décident presque tout) :

| Fichier | Écran | Titre (fr) |
|---|---|---|
| 1_today.jpg | Popover du jour | Buvez assez. Sans y penser. |
| 2_free.jpg | Réglages › Boissons | Gratuit. Sans abonnement. Sans compte. |
| 3_notification.jpg | Notification et ses actions | Un rappel, un clic, c'est noté. |
| 4_days.jpg | Réglages › Rappels : jours de travail et jours off | Jours de travail. Jours off. |
| 5_stats.jpg | Tableau de bord (30 jours), et la carte du mois rendue par l'app | Vos habitudes, d'un coup d'œil. |
| 6_challenges.jpg | Popover, carte du défi dépliée | Des défis qui restent calmes. |
| 7_everywhere.jpg | Menu de l'icône, widget, et une capture de l'iPhone | Sur votre Mac. Et votre iPhone. |
| iphone_1_today.jpg | Aujourd'hui en disposition Essentiel | Buvez assez. Sans y penser. |
| iphone_2_free.jpg | Capture iPhone + popover Mac | Gratuit. Sans abonnement. Sans compte. |
| iphone_3_drinks.jpg | Journal du jour, formulaire d'ajout : choix de la boisson, part d'eau de chaque prise | Tout ce que vous buvez compte. |
| iphone_4_adapt.jpg | Aujourd'hui avec la plaque Sport | Un objectif qui suit votre journée. |
| iphone_5_challenges.jpg | Détail d'un défi en cours | Une habitude de plus, en une semaine. |
| iphone_6_streak.jpg | Feuille Série, et la carte « 7 jours réguliers » rendue par l'app | Une série qui pardonne. |
| iphone_7_dashboard.jpg | Tableau de bord (un an de données) | Vos progrès, d'un coup d'œil. |
| iphone_8_everywhere.jpg | Planche dessinée : widgets, Centre de contrôle, Siri | Sans même ouvrir l'app. |

Titres et sous-titres des 9 langues : `captions.json` (clés `<écran>` pour le Mac,
`iphone_<écran>` pour l'iPhone). Une phrase n'est écrite qu'à cet endroit. « Gratuit. Sans
abonnement. Sans compte. » sert aux deux fiches : une seule ligne par langue (`free`), puis
les deux rendus.

Les quinze images racontent une seule histoire. Toutes les captures partent du même journal
(`-HBDrinks shots`) : un an de données, objectif constant, aujourd'hui à 75 %, série de
31 jours, record 47, 335 jours réguliers. L'interface redessinée (Mac entier, widgets) lit les
mêmes chiffres dans `demo.json`, que `DrinkShotsSeedTests` recalcule depuis `DrinkDemo` : le
test échoue dès qu'ils s'écartent, et donne le contenu attendu. Le jour est celui des captures
(`build/shots/ios/<langue>/date.txt`, écrit avec la feuille Série).

## Comment c'est fait

`template.html` redessine l'interface de HydroBar en HTML : popover, notification,
fenêtre de réglages, widget, menu de l'icône. Les géométries viennent des vues SwiftUI
(anneau de 180 pt, trait de 12 pt, popover de 320 pt), et **tous les textes de
l'interface viennent du catalogue de l'app** (`Localizable.xcstrings`). Une chaîne
renommée dans l'app l'est donc aussi dans les captures, et une chaîne absente fait
échouer le rendu.

| Fichier | Rôle |
|---|---|
| `captions.json` | titre et sous-titre de chaque écran, par langue |
| `demo.json` | chiffres du journal de démonstration, vérifiés par `DrinkShotsSeedTests` |
| `data.cjs` | contenu de chaque écran : valeurs de démonstration, dates et unités de la locale |
| `strings.cjs` | lecture du catalogue, formatage des quantités comme `AppUnit.format` |
| `template.html` | mise en page et dessin de l'interface Mac |
| `template-ios.html` | composition iPhone : capture du simulateur dans un cadre, mer, goutte |
| `felt-store.js`, `felt-store.css` | la feutrine de la fiche, pour les deux gabarits : ciels, mer, étoiles, goutte, titres |
| `felt.html` | la matière : trame, chiffres et goutte des cartes de l'app, brins de la fiche |
| `store-ios.sh` | captures puis rendu iPhone, en une commande |
| `popover.js`, `popover.css` | dessin du popover, partagé par les deux gabarits |
| `symbols.swift` | les symboles SF de l'interface Mac, tirés du système à chaque rendu (`build/shots/symbols/`, hors git) |
| `capture-ios.sh` | captures brutes de l'iPhone au simulateur (`build/shots/ios/`, hors git) |
| `render.cjs` | rendu avec Chromium (Playwright), et contrôles : textes qui débordent, titre et interface sous la goutte ou la carte, mer continue d'une image à l'autre |

Les unités suivent l'usage de chaque pays : onces aux États-Unis, centilitres en Europe,
millilitres au Brésil, au Japon et en Chine.

## Mac : recréation fidèle ; iPhone : vraies captures

Les images Mac recréent l'interface ; elles ne sont pas des captures de l'app qui tourne.
Deux exceptions, de vraies images de l'app : la carte du mois (5) et l'iPhone (7).
Les images iPhone, elles, partent de vraies captures du simulateur (le popover de
l'écran 2 est une recréation), sauf l'écran 8 « Partout » : une planche dessinée par
`template-ios.html` (widgets petit et moyen d'après `HydroBarWidget.swift`, commande
`AddWaterControl.swift`, phrase Siri « Add water in HydroBar » et sa traduction tirée
de `AppShortcuts.xcstrings`). Tout y montre le même moment que les captures : 75 %.
Avant de les envoyer, compare-les à l'app sur un Mac. Règle 2.3 de l'App Store
(métadonnées exactes) : les captures doivent montrer l'app en usage. Légendes et
popover sont donc à mettre à jour dès que l'interface change, puis les deux
rendus à refaire. Si un écran a changé, corrige le gabarit : toutes les langues
suivent. Sur un Mac, les polices système (SF Pro, Hiragino,
PingFang) remplacent automatiquement Inter et les polices de secours.

## La feutrine des deux fiches

Style validé sur maquette : [spec](../../docs/superpowers/specs/2026-12-22-fiche-app-store-feutrine-design.md).
Un ciel par rang d'image, une mer cousue qui continue d'une image à l'autre, la goutte sur
les images 1, 2 et 8 de l'iPhone, 1, 2 et 6 du Mac, dont le bureau est tendu dans un cadre
de feutrine crème cousu de bleu. `felt-store.js` peint tout dans le repère de la fiche entière :
l'image de rang n montre la bande qui commence à (n − 1) × largeur, brins compris.

Les coupures de ligne d'un titre sont dans `captions.json` (`\n`) ; le titre rétrécit s'il
ne tient pas ou touche la goutte. `render.cjs` signale, et sort en erreur :

- un texte qui déborde, ou un titre trop réduit pour une vignette (moins de 53 points sur iPhone, 52 sur Mac) ;
- la goutte sur le titre ou devant l'interface ;
- sur le Mac, l'iPhone ou la goutte qui mord sur le bureau, un élément d'interface qui en sort ;
- une image qui ne fait pas 1320 × 2868, ou 2880 × 1800 ;
- une mer qui ne se raccorde pas entre deux images.

Une planche contact par langue (taille d'une vignette de recherche, puis en grand) :
`build/verif/fiche/iphone-<langue>.png` et `mac-<langue>.png`. Un œil dessus avant tout envoi.

## Fond du DMG

`dmg-background.html` est la source du fond de la fenêtre du DMG (660 × 400 points).
Après une modification, refais `src/scripts/dmg/DMG-background.tiff`, qui contient le rendu
en 1x et en 2x :

```sh
chrome=~/Library/Caches/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-*/chrome-headless-shell
for scale in 1 2; do
  $chrome --headless --hide-scrollbars --window-size=660,400 --force-device-scale-factor=$scale \
    --screenshot=/tmp/dmg-bg@${scale}x.png "file://$PWD/marketing/dmg-background.html"
done
tiffutil -cathidpicheck /tmp/dmg-bg@1x.png /tmp/dmg-bg@2x.png -out src/scripts/dmg/DMG-background.tiff
```

Les positions des icônes sont dans `src/scripts/dmg/dmg-settings.py` : le fond et elles vont
ensemble. Le workflow Release joint une capture de la fenêtre telle que le Finder
l'ouvre (`dmg-window.png`).
