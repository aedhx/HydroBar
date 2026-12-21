# Visuels de HydroBar

Ce dossier génère :

- les **captures App Store**, 12 écrans × 9 langues : 6 Mac en 2880 × 1800 dans
  `src/fastlane/screenshots/<langue>/`, 6 iPhone en 1320 × 2868 dans
  `src/fastlane/screenshots_ios/<langue>/` (deux dossiers, deux envois : voir
  [PUBLICATION_MAC_APP_STORE.md](../../docs/PUBLICATION_MAC_APP_STORE.md) § 4) ;
- les **images du README** et l'**aperçu social GitHub** dans `Resources/v2/`, à la racine du dépôt.

```bash
cd src/marketing
npm install
npx playwright install chromium   # une seule fois
npm run screenshots               # captures App Store Mac (ou : node render.cjs --only fr-FR)
npm run screenshots:ios           # captures App Store iPhone (après capture-ios.sh)
npm run readme                    # images du README
```

## Deux chaînes

```bash
# iPhone (simulateur « HydroBar Shots », build Debug), entre 10 h et 18 h 20
src/marketing/capture-ios.sh            # --only <langue>, --screen <écran>, --force (hors fenêtre)
node src/marketing/render.cjs --ios     # screenshots_ios/<langue>/iphone_<n>_<écran>.jpg, 1320 × 2868
# Mac
node src/marketing/render.cjs           # <n>_<écran>.jpg, 2880 × 1800
```

Idéal : vers 15 h 20. Le script refuse de tourner hors de 10 h – 18 h 20 (sauf `--force`),
écrit l'heure figée dans `build/shots/ios/clock.txt` (le repère d'allure du popover de
l'écran 6 la suit), affiche l'heure de la barre d'état en 24 h dans toutes les langues (simctl n'accepte plus qu'une date ISO), et
un passage partiel (`--only`, `--screen`) laisse aux autres langues leur ancienne heure.

Pourquoi cette fenêtre : le total du jour de la démo est fixe (75 % de l'objectif) et
l'allure attendue court linéairement de 8 h à 22 h (`HydrationPace`), donc 75 % ne se
lit « Dans les temps » qu'avant 18 h 30 environ ; une exécution dure à peu près 5 min,
d'où 18 h 20. L'heure de la barre d'état est figée au lancement et le journal du jour
se place avant elle (dernière prise 25 min avant, première à 7 h 30 au plus tôt) :
avant 10 h, ces prises n'ont plus que deux heures environ pour se répartir et se
tassent. Il n'y a pas d'autre raison à 10 h.

Toujours dans cet ordre : capture, puis `--ios`, puis Mac. Le popover est dessiné
par `popover.js` / `popover.css`, partagés par les deux gabarits (l'écran 6
iPhone l'affiche aussi) : après toute modification du popover, refaire les deux
rendus. Unités : onces en en-US, centilitres pour les langues européennes,
millilitres en ja et zh-Hans.

Les 12 écrans :

| Fichier | Écran | Titre (fr) |
|---|---|---|
| 1_today.jpg | Popover du jour | Buvez assez. Sans y penser. |
| 2_notification.jpg | Notification et ses actions | Des rappels utiles |
| 3_days.jpg | Réglages › Rappels, jours off | Jours de travail. Jours off. |
| 4_stats.jpg | Tableau de bord (30 jours, filtres) | Suivez vos progrès |
| 5_challenges.jpg | Carte Défis du popover | Des défis qui restent calmes. |
| 6_everywhere.jpg | Menu de l'icône, widget | Sur votre Mac. Et votre iPhone. |
| iphone_1_today.jpg | Aujourd'hui : anneau, rangée des boissons | Buvez assez. Sans y penser. |
| iphone_2_drinks.jpg | Réglages › Boissons (chaque boisson, sa part d'eau) | Tout ce que vous buvez compte. |
| iphone_3_adapt.jpg | Aujourd'hui avec la plaque Chaleur | Un objectif qui suit votre journée. |
| iphone_4_challenges.jpg | Détail d'un défi en cours | Des défis qui restent calmes. |
| iphone_5_dashboard.jpg | Tableau de bord (un an de données) | Vos progrès, d'un coup d'œil. |
| iphone_6_free.jpg | Capture iPhone + popover Mac | Gratuit. Sans abonnement. Sans compte. |

Titres et sous-titres des 9 langues : `captions.json` (clés `<écran>` pour le Mac,
`iphone_<écran>` pour l'iPhone).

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
| `data.cjs` | contenu de chaque écran : valeurs de démonstration, dates et unités de la locale |
| `strings.cjs` | lecture du catalogue, formatage des quantités comme `AppUnit.format` |
| `template.html` | mise en page et dessin de l'interface Mac |
| `template-ios.html` | composition iPhone : capture du simulateur dans un cadre, titre, sous-titre |
| `popover.js`, `popover.css` | dessin du popover, partagé par les deux gabarits |
| `capture-ios.sh` | captures brutes de l'iPhone au simulateur (`build/shots/ios/`, hors git) |
| `render.cjs` | rendu avec Chromium (Playwright), et contrôle des textes qui débordent |

Les unités suivent l'usage de chaque pays : onces aux États-Unis, centilitres en Europe,
millilitres au Japon et en Chine.

## Mac : recréation fidèle ; iPhone : vraies captures

Les images Mac recréent l'interface ; elles ne sont pas des captures de l'app qui tourne.
Les images iPhone, elles, partent de vraies captures du simulateur (le popover de
l'écran 6 est une recréation).
Avant de les envoyer, compare-les à l'app sur un Mac. Règle 2.3 de l'App Store
(métadonnées exactes) : les captures doivent montrer l'app en usage. Légendes et
popover sont donc à mettre à jour dès que l'interface change, puis les deux
rendus à refaire. Si un écran a changé, corrige le gabarit : toutes les langues
suivent. Sur un Mac, les polices système (SF Pro, Hiragino,
PingFang) remplacent automatiquement Inter et les polices de secours.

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
