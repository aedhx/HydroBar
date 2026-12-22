# Cartes de partage en feutrine et écran « Essentiel » : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** remplacer les cartes de partage (jalons, bilan du mois) par des cartes en feutrine dont les vagues et les gouttes viennent des vrais jours, et donner à l'écran Aujourd'hui deux dispositions, Essentiel et Complet, choisies dans une nouvelle étape de l'accueil iPhone.

**Architecture:** la géométrie (vagues, places, calendrier de gouttes), les dispositions, les étapes et l'arbitrage des plaques sont de la logique pure dans HydroBarCore, testée. Un script Node prépare sept images (trame, quatre chiffres, anneau, goutte) dans un catalogue de HydroBarUI. SwiftUI assemble les cartes à 1 080 × 1 350 points ; `FeltCardRenderer` les rend une fois en image, et cette image est à la fois ce qu'on voit et ce qu'on partage. `RootView` présente la carte de jalon au-dessus du pager.

**Tech Stack:** SwiftUI (iOS 18, macOS 15.1), `ImageRenderer`, Swift Testing hébergé dans l'app Mac (`@testable import HydroBar`), String Catalogs, Node et Playwright (déjà dans `src/marketing`).

**Spec:** `docs/superpowers/specs/2026-12-22-cartes-feutrine-ecran-essentiel-design.md`. Maquettes : `docs/superpowers/specs/assets/2026-12-22-cartes-feutrine.jpg` et `2026-12-22-accueil-ecran.png`.

**Prérequis :** le lot `docs/superpowers/plans/2026-12-22-corrections-audit.md` est entièrement commité. Tous les chemins `HydroBar…/` ci-dessous partent de `src/HydroBar/`.

## Écarts et précisions par rapport à la spec

1. **« jours réguliers » n'est pas une clé nouvelle.** `regular days` existe déjà dans le catalogue, traduite dans les neuf langues, sans le nombre. Elle est réutilisée.
2. **« Meilleur jour » n'était affiché nulle part ailleurs.** La spec dit qu'il « reste dans les statistiques », mais seule l'ancienne carte le montrait. Il passe donc en une ligne sous la carte, dans le tableau de bord, hors de l'image.
3. **Le chiffre et l'anneau s'arrêtent au-dessus de la plus haute vague possible.** La maquette cachait le bas du 7 ; le texte de la spec prime. Les vagues commencent plus bas (700 px) et les chiffres sont un peu plus petits. Un test le vérifie pour les cinq jalons, avec le vrai contour de la goutte.
4. **Chiffres et anneau sont des découpes blanches sans texture**, teintées puis tramées en SwiftUI. Images plus légères (552 Ko en tout, pour 1,5 Mo permis) et grain continu. Les bords des vagues sont nets, pas effilochés : un bord irrégulier demanderait un filtre.
5. **À l'écran, la carte est l'image partagée elle-même**, pas une vue équivalente : identiques par construction. Le bilan du mois n'est rendu de nouveau que si son contenu change, 300 ms après le dernier changement (« Maintenir pour ajouter » change le total 20 fois par seconde).
6. **Bilan : textes et cas limites.** « par jour en moyenne » (clé existante) ; Y de « X jours sur Y » reste le nombre de jours suivis, comme aujourd'hui ; nom du mois sans l'année ; un objectif nul donne une goutte claire et vide.
7. **La goutte de l'icône disparaît du bilan quand la dernière semaine a besoin de sa place** (deux mois sur sept environ, et seulement une fois ces jours passés). Les semaines comptées sont celles du mois entier : le calendrier ne saute pas en cours de mois.
8. **Dispositions.** Une combinaison libre se voit dans la miniature d'Essentiel, sans rien cocher. Tout allumer à partir d'Essentiel ne donne pas Complet : « Boissons du jour » n'a pas d'interrupteur dans l'accueil (la spec n'en liste que quatre).
9. **`todayLayout` absent → Essentiel dans l'accueil ; présent mais vide → Complet.** Un iPhone qui ne passe pas par l'accueil reste sur Complet, comme toute valeur vide.
10. **« Afficher une suggestion de défi sur Aujourd'hui » remontre aussi la pastille.** Sans cela, l'interrupteur serait sans effet en Essentiel.
11. **`OnboardingStep` n'a plus de `rawValue`** : ce sont deux listes, `phone` (six) et `mac` (cinq). Les tests tournent sur Mac et vérifient les deux.
12. **Une carte rouverte se pose sur la feuille Série** : ni gerbe, ni vibration, ni annonce, ni marquage.
13. **Sous-titre de l'étape** : celui de la spec, pas celui de la maquette, plus long.
14. **La note s'appelle « Objectif largement dépassé »** dans le catalogue français ; la spec écrit « bien dépassé ». Le libellé ne change pas.
15. **`CardRect` au lieu de `CGRect` dans Core.** La garde `check-core-standalone.sh` compile Core avec Foundation seule, où `CGRect` n'a ni initialiseur ni géométrie. FeltKit convertit.
16. **L'anneau du premier jalon est l'image `FeltNumeral1`**, pour garder une seule règle de nom.

**Vérifié pendant l'écriture**, dans une copie hors du dépôt partant du commit 29f07a1 : après chaque tâche, la cible iPhone passe la vérification de types (`swiftc -typecheck`), et l'app Mac et tous ses tests compilent avec SwiftPM ; les tests nouveaux ou modifiés passent, sauf `everyImageIsInTheApp`, qui a besoin du catalogue compilé par Xcode ; les deux gardes de Core passent. Cartes et miniatures rendues et regardées, les titres en huit langues (toutes sauf l'anglais). **Pas vérifié** : `xcodebuild`, la suite complète, le simulateur, un appareil.

## Choix retenus après l'écriture du plan (22 décembre 2026)

Annoncés à Antoine, qui peut encore les changer :

1. La goutte s'efface du bilan quand les derniers jours prennent sa place : accepté.
2. Un iPhone qui saute l'accueil (données déjà dans iCloud) reste en Complet : accepté.
3. Cartes du Mac : mêmes polices que sur l'iPhone. L'image partagée doit être identique. À faire dans
   la Task 5 : copier `BricolageGrotesque.ttf` et `InstrumentSans.ttf` dans un dossier propre à la
   cible Mac (`HydroBar/Fonts/`, dossier synchronisé) et les enregistrer au premier rendu d'une carte
   (`CTFontManagerRegisterFontsForURL`), avec un test qui vérifie que les deux familles existent.
4. La capture App Store 1 montre la disposition Essentiel.

## Dépendances envers le lot d'audit

Repérer le code par son symbole, jamais par un numéro de ligne : le lot d'audit déplace du code.

| Symbole | Tâche d'audit | Utilisé par |
|---|---|---|
| `DayMath.day(_ offset: Int, after start: Date, calendar: Calendar) -> Date?` | 6 | Tasks 2 et 3 |
| `HydrationManager.todayForStats` interne (elle était `private`), puis dans `HydrationManager+Statistics.swift` avec `monthlySummaries` (`historyEntries` reste dans la classe) | 9, 12 | Tasks 4, 5, 7 |
| Garde `isJournalAvailable` en tête de `startChallenge` | 2 | Task 9 : `reveal` se place **après** la garde |
| Paramètre `unit:` des champs de quantité dans `OnboardingView.swift` et `+iOS.swift` | 7 | Task 10 (mêmes fichiers) |
| `ProgressPercent` et typographie française des catalogues | 10 | Tasks 5 et 8 (mêmes règles) |
| Retouches de `HydroBariOSApp.swift` et `TodayView.swift` | 2, 9, 10 | Tasks 6, 7, 11 (mêmes fichiers) |
| Recette § 18 | 11 | Task 12 : § 19 se place après |

Avant la Task 1 :

```bash
grep -rn "static func day(_ offset" src/HydroBar/HydroBarCore/DayMath.swift
grep -rnE "var (todayForStats|monthlySummaries|historyEntries)" src/HydroBar/HydroBarShared
grep -n "^## 18" docs/TESTFLIGHT_IOS.md
```

Expected: une ligne pour `day` ; trois propriétés dont aucune n'est `private var` (`private(set)` convient) ; le § 18. Sinon, le lot d'audit n'est pas fini : s'arrêter. Si une signature diffère, garder celle du dépôt et adapter l'appel.

## Global Constraints

- Branche `aedhx/ios-integration`. Avant **chaque** commit : `test "$(git branch --show-current)" = "aedhx/ios-integration"`. Pas de push. Jamais de `git stash` nu.
- Ne jamais éditer `project.pbxproj` : les dossiers sont synchronisés, un fichier créé au bon endroit rejoint ses cibles (`HydroBarUI` : apps Mac et iPhone ; `HydroBariOS` : iPhone seul).
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. TipKit seulement dans HydroBariOS.
- Format d'une carte : 1 080 × 1 350 px, opaque. Dans une carte : ni filtre calculé en direct, ni shader, ni flou de matière. `ImageRenderer` doit rendre exactement l'écran.
- Ciels : premier anneau `#f9b9a6`, 7 `#f79a63`, 30 `#8fd3b6`, 100 `#ffcf5c`, 365 `#27306f`. Poids des images : moins de 1,5 Mo.
- Aucune quantité sur une carte de jalon. Jamais la raison d'usage dans une image partagée. Un jour sans prise n'a ni trou ni couleur d'échec.
- `todayLayout` vide veut dire Complet, et n'est jamais réécrit sans geste. La disposition reste locale à l'iPhone.
- Toute nouvelle chaîne est traduite dans les 9 langues (en, de, es, fr, it, ja, nl, pt, zh-Hans) : clé en anglais, vouvoiement en français, U+202F avant `;` `:` `?` `!` `%` et dans les guillemets, apostrophe droite. Passer par `src/scripts/add-strings.py`.
- SwiftLint : fichier 600, type 400, ligne 160. `HydroBariOS` n'est pas dans `included` : y tenir les mêmes limites à la main.
- Ne jamais lancer l'app Mac Debug : elle partage les données de l'app installée. Simulateur « HydroBar Shots » uniquement.
- Ne jamais afficher `DEVELOPMENT_TEAM`. Ne pas committer `.superpowers/`, `build/`, `src/marketing/node_modules/`.
- Commits terminés par : `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`

Commandes, depuis la racine du worktree. Écrire ce bloc une fois dans `build/cartes.sh` (dossier ignoré par git), puis commencer chaque commande de test par `. build/cartes.sh` :

```bash
# SUITE : une seule suite, pendant qu'on itère
suite() { xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd "-only-testing:HydroBarTests/$1" CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"; }

# VERT : tout, en parallèle, avant chaque commit
vert() {
  mkdir -p build/verif
  (xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO > build/verif/test.log 2>&1; echo "TEST $?") &
  (xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim CODE_SIGNING_ALLOWED=NO > build/verif/ios.log 2>&1; echo "IOS $?") &
  (bash src/scripts/check-core-imports.sh > build/verif/gardes.log 2>&1 && bash src/scripts/check-core-standalone.sh >> build/verif/gardes.log 2>&1; echo "GARDES $?") &
  (/opt/homebrew/bin/swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml > build/verif/lint.log 2>&1; echo "LINT $?") &
  wait
  grep -hE "error:|✘" build/verif/*.log
}

compte() { xcrun xcresulttool get test-results summary --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'; }
```

« VERT » veut dire : `vert` écrit `TEST 0`, `IOS 0`, `GARDES 0`, `LINT 0` et aucune ligne d'erreur. Avant la Task 1, lancer `vert` puis `compte` et noter le total : il ne doit que monter. Une `suite` qui réussit sans avoir rien exécuté ne prouve rien : le vérifier avec `compte`. Un test existant qui contredit la spec est modifié dans la même tâche, et le message de commit le dit.

**Lire les blocs `diff`** : le contexte situe la retouche ; les en-têtes `@@` nomment la déclaration qui précède, sans numéro de ligne. Si le lot d'audit a changé une ligne de contexte, garder la sienne et appliquer seulement les lignes `+` et `-`.

---

### Task 1: Sources des maquettes et images de feutrine

**Files:**
- Create: `docs/superpowers/specs/assets/2026-12-22-cartes-feutrine/cartes.html`, `accueil.html`, `cut.py` (copies)
- Create: `src/marketing/felt.html`, `src/marketing/render-cards.cjs`
- Create (par le script) : `HydroBarUI/CardAssets.xcassets/`
- Modify: `src/marketing/README.md`
- Test: `HydroBarTests/CardAssetsTests.swift` (nouveau)

**Interfaces:**
- Consumes: `src/marketing/assets/drop.png` (goutte détourée, 644 × 916), `HydroBarBrand/Fonts/BricolageGrotesque.ttf`, `SourceCatalog` (`LocalizationCatalogTests.swift`)
- Produces: images `FeltTile` (432 × 432, grise, sans couture), `FeltDrop`, `FeltNumeral1` (l'anneau), `FeltNumeral7`, `FeltNumeral30`, `FeltNumeral100`, `FeltNumeral365` (blancs sur transparent)

- [ ] **Step 1: Copier les maquettes dans le dépôt**

Le dossier source est temporaire. S'il a disparu, sauter ce pas : le reste du plan n'en dépend pas, et les deux images de la spec suffisent.

```bash
SRC=/private/tmp/claude-501/-Users-antoinedx-orca-workspaces-HydroBar-damselfish/afb8c678-5d73-458c-ac15-74e6d8ed288c/scratchpad/cartes
DST=docs/superpowers/specs/assets/2026-12-22-cartes-feutrine
mkdir -p "$DST" && cp "$SRC/cartes.html" "$SRC/accueil.html" "$SRC/cut.py" "$DST/"
# goutte.png et les deux polices sont identiques, à l'octet près, à celles du dépôt : on y renvoie.
sed -i '' -e 's#href=goutte\.png#href=../../../../../src/marketing/assets/drop.png#g' \
  -e 's#url(BricolageGrotesque\.ttf#url(../../../../../src/HydroBar/HydroBarBrand/Fonts/BricolageGrotesque.ttf#g' \
  -e 's#url(InstrumentSans\.ttf#url(../../../../../src/HydroBar/HydroBarBrand/Fonts/InstrumentSans.ttf#g' \
  "$DST/cartes.html" "$DST/accueil.html"
grep -c "src/marketing/assets/drop.png" "$DST/cartes.html"
```

Expected: `1`. `cartes.html?d=A&c=7` (puis `1`, `30`, `100`, `365`, `m`) s'ouvre dans un navigateur et montre la direction A. `cut.py <icône> <sortie>` est la méthode de détourage qui a donné `drop.png`, à reprendre si l'icône change.

- [ ] **Step 2: Écrire le test**

`HydroBarTests/CardAssetsTests.swift` :

```swift
//
//  CardAssetsTests.swift
//  HydroBarTests
//
//  Les images des cartes de partage, préparées par src/marketing/render-cards.cjs
//  (spec Cartes en feutrine § 1.5) : présentes dans l'app, et légères.
//

import AppKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct CardAssetsTests {
    @Test(arguments: ["FeltTile", "FeltDrop", "FeltNumeral1", "FeltNumeral7", "FeltNumeral30", "FeltNumeral100", "FeltNumeral365"])
    func everyImageIsInTheApp(name: String) {
        #expect(NSImage(named: name) != nil)
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theImagesStayUnderOneAndAHalfMegabytes() {
        let folder = SourceCatalog.root.appendingPathComponent("HydroBarUI/CardAssets.xcassets")
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey])
        let total = (files?.allObjects as? [URL] ?? []).reduce(0) { sum, url in
            sum + ((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        #expect(total > 100_000)
        #expect(total < 1_500_000)
    }
}
```

- [ ] **Step 3: Le voir échouer**

Run: `suite CardAssetsTests`
Expected: `TEST FAILED`, huit échecs (sept images absentes, poids nul).

- [ ] **Step 4: Écrire la page et le script**

`src/marketing/felt.html` :

```html
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<title>HydroBar felt</title>
<style>
@font-face { font-family: Bricolage; src: url(../HydroBar/HydroBarBrand/Fonts/BricolageGrotesque.ttf); font-weight: 200 800; }
html, body { margin: 0; overflow: hidden; background: transparent; }
svg { display: block; }
text { font-family: Bricolage; font-weight: 800; font-variation-settings: "wdth" 100, "opsz" 96; }
</style>
</head>
<body>
<script>
// Les matières des cartes de partage (render-cards.cjs).
// ?part=tile&side=432          la trame de feutrine, en gris, qui se répète sans couture
// ?part=numeral&text=30&size=600   un chiffre blanc aux bords feutrés, sur fond transparent
// ?part=ring                   l'anneau du premier jalon, même traitement
// ?part=drop&height=560        la goutte de l'icône
const Q = new URLSearchParams(location.search);
const part = Q.get('part');
const svg = (width, height, defs, body) => {
  document.body.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}"><defs>${defs}</defs>${body}</svg>`;
};
// Bords irréguliers : une ondulation large, puis les fibres.
const edges = `<filter id="edges" x="0" y="0" width="1200" height="800" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency=".055 .06" numOctaves="2" seed="8" result="w"/>
  <feDisplacementMap in="SourceGraphic" in2="w" scale="7" result="a"/>
  <feTurbulence type="fractalNoise" baseFrequency=".42" numOctaves="2" seed="31" result="f"/>
  <feDisplacementMap in="a" in2="f" scale="9"/>
</filter>`;
if (part === 'tile') {
  // Le bruit est cousu sur `side`, répété 3 × 3, puis éclairé : render-cards
  // garde le carré du milieu, dont les quatre bords se raccordent.
  const side = Number(Q.get('side'));
  svg(side * 3, side * 3, `<filter id="felt" x="0" y="0" width="${side * 3}" height="${side * 3}" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
    <feTurbulence type="fractalNoise" baseFrequency=".34 .4" numOctaves="4" seed="28" stitchTiles="stitch" x="0" y="0" width="${side}" height="${side}" result="n"/>
    <feTile in="n" result="t"/>
    <feDiffuseLighting in="t" surfaceScale="2.1" diffuseConstant="1.12" lighting-color="#fff"><feDistantLight azimuth="235" elevation="58"/></feDiffuseLighting>
  </filter>`, `<rect width="${side * 3}" height="${side * 3}" fill="#fff" filter="url(#felt)"/>`);
} else if (part === 'numeral') {
  const size = Number(Q.get('size'));
  const text = Q.get('text');
  svg(1200, 800, edges, `<text x="60" y="720" font-size="${size}" fill="#fff" letter-spacing="${text.length > 2 ? -22 : -30}" filter="url(#edges)">${text}</text>`);
} else if (part === 'ring') {
  svg(1200, 800, edges, `<circle cx="400" cy="400" r="225" fill="none" stroke="#fff" stroke-width="104" filter="url(#edges)"/>`);
} else {
  const height = Number(Q.get('height'));
  const width = Math.round(height * 644 / 916);
  svg(width, height, '', `<image href="assets/drop.png" width="${width}" height="${height}"/>`);
}
</script>
</body>
</html>
```

`src/marketing/render-cards.cjs` :

```js
#!/usr/bin/env node
// Rend les images des cartes de partage à partir de felt.html et de
// assets/drop.png (la goutte de l'icône).
//
//   node src/marketing/render-cards.cjs
//
// Écrit src/HydroBar/HydroBarUI/CardAssets.xcassets : la trame de feutrine, les
// chiffres et l'anneau des jalons, la goutte. À relancer si l'icône change.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const REPO = path.join(__dirname, '../..');
const OUT = path.join(REPO, 'src/HydroBar/HydroBarUI/CardAssets.xcassets');
const TILE = 432;
const NUMERALS = { 7: 760, 30: 600, 100: 500, 365: 455 };
const DROP = 560;
const BUDGET = 1.5 * 1024 * 1024;
const INFO = { info: { author: 'xcode', version: 1 } };

const write = (name, extension, data) => {
  const folder = path.join(OUT, `${name}.imageset`);
  fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(path.join(folder, `${name}.${extension}`), data);
  const contents = { images: [{ filename: `${name}.${extension}`, idiom: 'universal' }], ...INFO };
  fs.writeFileSync(path.join(folder, 'Contents.json'), JSON.stringify(contents, null, 2) + '\n');
  console.log(`✓ ${name} : ${Math.round(data.length / 1024)} Ko`);
  return data.length;
};

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, 'Contents.json'), JSON.stringify(INFO, null, 2) + '\n');
  const browser = await chromium.launch();
  const shoot = async (query, width, height, options) => {
    const page = await browser.newPage({ viewport: { width, height } });
    await page.goto(`file://${path.join(__dirname, 'felt.html')}?${query}`, { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.load('800 100px Bricolage'));
    await page.waitForTimeout(300);
    const data = await page.screenshot(options);
    await page.close();
    return data;
  };
  // Les bords transparents d'un chiffre sont coupés : son cadre est son dessin.
  const trim = async (png) => {
    const page = await browser.newPage();
    const url = await page.evaluate(async (source) => {
      const image = new Image();
      image.src = source;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = image.width;
      canvas.height = image.height;
      const context = canvas.getContext('2d');
      context.drawImage(image, 0, 0);
      const { data } = context.getImageData(0, 0, image.width, image.height);
      let [left, top, right, bottom] = [image.width, image.height, 0, 0];
      for (let y = 0; y < image.height; y += 1) {
        for (let x = 0; x < image.width; x += 1) {
          if (data[(y * image.width + x) * 4 + 3] < 8) continue;
          left = Math.min(left, x); right = Math.max(right, x);
          top = Math.min(top, y); bottom = Math.max(bottom, y);
        }
      }
      const cut = document.createElement('canvas');
      cut.width = right - left + 1;
      cut.height = bottom - top + 1;
      cut.getContext('2d').drawImage(image, -left, -top);
      return { url: cut.toDataURL('image/png'), width: cut.width, height: cut.height };
    }, `data:image/png;base64,${png.toString('base64')}`);
    await page.close();
    console.log(`  ${url.width} × ${url.height}`);
    return Buffer.from(url.url.split(',')[1], 'base64');
  };

  let total = write('FeltTile', 'jpg', await shoot(`part=tile&side=${TILE}`, TILE * 3, TILE * 3, {
    type: 'jpeg', quality: 90, clip: { x: TILE, y: TILE, width: TILE, height: TILE },
  }));
  for (const [text, size] of Object.entries(NUMERALS)) {
    total += write(`FeltNumeral${text}`, 'png',
      await trim(await shoot(`part=numeral&text=${text}&size=${size}`, 1200, 800, { omitBackground: true })));
  }
  total += write('FeltNumeral1', 'png', await trim(await shoot('part=ring', 1200, 800, { omitBackground: true })));
  const width = Math.round(DROP * 644 / 916);
  total += write('FeltDrop', 'png', await shoot(`part=drop&height=${DROP}`, width, DROP, { omitBackground: true }));
  await browser.close();
  console.log(`Total : ${Math.round(total / 1024)} Ko`);
  if (total > BUDGET) throw new Error('Plus de 1,5 Mo : réduire TILE, DROP ou la qualité du JPEG.');
})().catch((e) => { console.error(e); process.exit(1); });
```

`src/marketing/README.md` :

````diff
@@ npm run screenshots               # captures App Store Mac (ou : node render.cjs @@
 npm run screenshots:ios           # captures App Store iPhone (après capture-ios.sh)
 npm run readme                    # images du README
 node render-icons.cjs             # icônes iPhone, pack Soutien et Mac (icon.html)
+node render-cards.cjs             # images des cartes de partage de l'app (felt.html), après une nouvelle icône
 ```
 
 ## Deux chaînes
````

- [ ] **Step 5: Rendre les images**

```bash
[ -d src/marketing/node_modules/playwright ] || (cd src/marketing && npm install && npx playwright install chromium)
node src/marketing/render-cards.cjs
```

Expected (à quelques Ko près) :

```
✓ FeltTile : 101 Ko
  370 × 511
✓ FeltNumeral7 : 19 Ko
  650 × 419
✓ FeltNumeral30 : 36 Ko
  689 × 350
✓ FeltNumeral100 : 34 Ko
  728 × 318
✓ FeltNumeral365 : 41 Ko
  560 × 560
✓ FeltNumeral1 : 32 Ko
✓ FeltDrop : 289 Ko
Total : 552 Ko
```

Ouvrir les sept images : trame régulière, chiffres entiers aux bords feutrés, aucun rognage.

- [ ] **Step 6: GREEN et commit**

Run: `suite CardAssetsTests`, puis `vert`.
Expected: `TEST SUCCEEDED`, puis VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add docs/superpowers/specs/assets/2026-12-22-cartes-feutrine src/marketing/felt.html src/marketing/render-cards.cjs src/marketing/README.md src/HydroBar/HydroBarUI/CardAssets.xcassets src/HydroBar/HydroBarTests/CardAssetsTests.swift && git commit -m "Cartes : trame de feutrine, chiffres et goutte rendus par un script du dépôt

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 2: Vagues et scène d'un jalon (Core)

**Files:**
- Create: `HydroBarCore/FeltWaves.swift`, `HydroBarCore/MilestoneScene.swift`
- Test: `HydroBarTests/FeltWavesTests.swift` (nouveau)

**Interfaces:**
- Consumes: `HistoryEntry(date:amountMl:targetMl:)`, `HydrationStats.Today(date:amountMl:targetMl:)`, `Milestone.requiredDays: Int?`, `DayMath.day(_:after:calendar:)`
- Produces: `FeltCard.width`, `.height: Double` ; `CardRect(x:y:width:height:)` avec `midX`, `midY`, `maxX`, `maxY`, `intersects(_:)` ; `FeltWave(baseline:amplitude:wavelength:phase:)` avec `reach: Double` et `y(at: Double) -> Double`
- Produces: `FeltWaves.count = 7`, `.firstInFront = 3`, `.share(amountMl:targetMl:) -> Double`, `.shares(history:today:calendar:) -> [Double]`, `.waves(shares:) -> [FeltWave]`, `.highestCrest(_ index: Int) -> Double`
- Produces: `MilestoneScene` (`numeral: CardRect`, `mascot: CardRect`, `star: Star?`, `isNight: Bool`, `mascotTilt`, `mascotAspect`, `smileBottom`), `Milestone.scene`, `Milestone.numeralAsset: String`

- [ ] **Step 1: Écrire les tests**

`HydroBarTests/FeltWavesTests.swift` :

```swift
//
//  FeltWavesTests.swift
//  HydroBarTests
//
//  Les vagues et la scène d'une carte de jalon (spec Cartes en feutrine
//  § 1.2 et 1.3) : parts des sept jours, même entrée même dessin, chiffre et
//  sourire jamais masqués.
//

import Foundation
import Testing
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    paris.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

@Suite struct FeltWavesTests {
    @Test func aShareStaysBetweenZeroAndOne() {
        #expect(FeltWaves.share(amountMl: 0, targetMl: 2000) == 0)
        #expect(FeltWaves.share(amountMl: 1000, targetMl: 2000) == 0.5)
        #expect(FeltWaves.share(amountMl: 2000, targetMl: 2000) == 1)
        #expect(FeltWaves.share(amountMl: 5000, targetMl: 2000) == 1)
        #expect(FeltWaves.share(amountMl: -10, targetMl: 2000) == 0)
        // Objectif nul : ni division par zéro, ni jour plein.
        #expect(FeltWaves.share(amountMl: 1000, targetMl: 0) == 0)
    }

    @Test func sharesCoverTheLastSevenDaysOldestFirst() {
        let history = [HistoryEntry(date: date(2026, 12, 15), amountMl: 2000, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 16), amountMl: 500, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 21), amountMl: 3000, targetMl: 2000),
                       // L'entrée du jour a un temps de retard : `today` fait foi.
                       HistoryEntry(date: date(2026, 12, 22), amountMl: 100, targetMl: 2000)]
        let today = HydrationStats.Today(date: date(2026, 12, 22, 15), amountMl: 1500, targetMl: 2000)
        #expect(FeltWaves.shares(history: history, today: today, calendar: paris) == [0.25, 0, 0, 0, 0, 1, 0.75])
        #expect(FeltWaves.shares(history: [], today: today, calendar: paris) == [0, 0, 0, 0, 0, 0, 0.75])
    }

    /// Le 25 octobre 2026 dure 25 heures à Paris : aucun jour sauté ni doublé.
    @Test func sharesCrossAClockChange() {
        let history = (19...24).map { HistoryEntry(date: date(2026, 10, $0), amountMl: Double($0) * 10, targetMl: 1000) }
        let today = HydrationStats.Today(date: date(2026, 10, 25, 23), amountMl: 250, targetMl: 1000)
        #expect(FeltWaves.shares(history: history, today: today, calendar: paris)
                == [0.19, 0.2, 0.21, 0.22, 0.23, 0.24, 0.25])
    }

    @Test func sevenWavesWhateverTheInput() {
        #expect(FeltWaves.waves(shares: []).count == 7)
        #expect(FeltWaves.waves(shares: [1]).last == FeltWaves.waves(shares: [0, 0, 0, 0, 0, 0, 1]).last)
        #expect(FeltWaves.waves(shares: Array(repeating: 1, count: 9)) == FeltWaves.waves(shares: Array(repeating: 1, count: 7)))
        #expect(FeltWaves.waves(shares: [4]) == FeltWaves.waves(shares: [1]))
    }

    @Test func theWaveFollowsTheShareAndNeverVanishes() {
        let empty = FeltWaves.waves(shares: Array(repeating: 0, count: 7))
        let half = FeltWaves.waves(shares: Array(repeating: 0.5, count: 7))
        let full = FeltWaves.waves(shares: Array(repeating: 1, count: 7))
        for index in 0..<7 {
            #expect(empty[index].amplitude > 0)
            #expect(empty[index].amplitude < 10)
            #expect(empty[index].amplitude < half[index].amplitude)
            #expect(half[index].amplitude < full[index].amplitude)
        }
    }

    @Test func theSameWeekDrawsTheSameWaves() {
        let shares = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]
        let first = FeltWaves.waves(shares: shares)
        let second = FeltWaves.waves(shares: shares)
        #expect(first == second)
        for x in stride(from: 0.0, through: 1080, by: 20) {
            #expect(first.map { $0.y(at: x) } == second.map { $0.y(at: x) })
        }
    }

    /// `highestCrest` est bien une borne : aucune vague ne passe au-dessus.
    @Test(arguments: [0.0, 0.3, 0.7, 1.0])
    func noWaveRisesAboveItsHighestCrest(share: Double) {
        for (index, wave) in FeltWaves.waves(shares: Array(repeating: share, count: 7)).enumerated() {
            for x in stride(from: 0.0, through: 1080, by: 5) {
                #expect(wave.y(at: x) >= FeltWaves.highestCrest(index) - 0.001)
            }
        }
    }
}

@Suite struct MilestoneSceneTests {
    /// Contour de la goutte (`src/marketing/assets/drop.png`), en parts de la
    /// largeur et de la hauteur : le bord gauche, ligne par ligne.
    private static let leftEdge: [(y: Double, x: Double)] = [
        (0.0, 0.5), (0.05, 0.36), (0.1, 0.31), (0.15, 0.269), (0.2, 0.231), (0.25, 0.195), (0.3, 0.16), (0.35, 0.127),
        (0.4, 0.096), (0.45, 0.066), (0.5, 0.038), (0.55, 0.018), (0.6, 0.008), (0.65, 0.008), (0.7, 0.015),
    ]

    /// Un point de l'image de la goutte, penchée autour de son centre.
    private func place(_ x: Double, _ y: Double, in frame: CardRect) -> (x: Double, y: Double) {
        let angle = MilestoneScene.mascotTilt * .pi / 180
        let dx = (x - 0.5) * frame.width
        let dy = (y - 0.5) * frame.height
        return (frame.midX + dx * cos(angle) - dy * sin(angle), frame.midY + dx * sin(angle) + dy * cos(angle))
    }

    @Test(arguments: Milestone.allCases)
    func theNumeralIsNeverHidden(milestone: Milestone) {
        let scene = milestone.scene
        #expect(scene.numeral.x >= 0 && scene.numeral.y >= 0)
        #expect(scene.numeral.maxY < FeltWaves.highestCrest(0))
        for edge in Self.leftEdge {
            let point = place(edge.x, edge.y, in: scene.mascot)
            // Un chiffre finit par une rondeur : le cadre suffit, à 12 px près.
            let isBeside = point.x > scene.numeral.maxX - 12 || point.y > scene.numeral.maxY || point.y < scene.numeral.y
            #expect(isBeside, "\(milestone) \(edge.y)")
        }
    }

    @Test(arguments: Milestone.allCases)
    func theSmileIsNeverHidden(milestone: Milestone) {
        // Le sourire va de 20 à 52 % de la largeur et de 71 à 87 % de la hauteur.
        for x in [0.2, 0.52] {
            let point = place(x, 0.871, in: milestone.scene.mascot)
            #expect(point.y < FeltWaves.highestCrest(FeltWaves.firstInFront), "\(milestone) \(x)")
        }
    }

    @Test func onlyTheFirstRingHasNoStarAndOnlyTheYearIsNight() {
        #expect(Milestone.allCases.filter { $0.scene.star == nil } == [.firstRing])
        #expect(Milestone.allCases.filter(\.scene.isNight) == [.days365])
        #expect(Milestone.allCases.map(\.numeralAsset)
                == ["FeltNumeral1", "FeltNumeral7", "FeltNumeral30", "FeltNumeral100", "FeltNumeral365"])
    }
}
```

- [ ] **Step 2: Les voir échouer**

Run: `suite FeltWavesTests`
Expected: `error: cannot find 'FeltWaves' in scope`, `error: value of type 'Milestone' has no member 'scene'`, `TEST FAILED`.

- [ ] **Step 3: Écrire les vagues**

`HydroBarCore/FeltWaves.swift` :

```swift
//
//  FeltWaves.swift
//  HydroBarCore
//
//  Les vagues des cartes de partage (spec Cartes en feutrine § 1.3) : une par
//  jour, les 7 derniers jours, du plus ancien au plus récent. L'amplitude
//  suit la part d'objectif atteinte. Même entrée, même dessin : aucun hasard.
//  Repère des cartes : 1 080 × 1 350, un point par pixel. Pur.
//

import Foundation

enum FeltCard {
    static let width = 1080.0
    static let height = 1350.0
}

/// Un cadre dans le repère des cartes. Core compile avec Foundation seule, où
/// `CGRect` n'a ni initialiseur ni géométrie ; FeltKit fait le pont.
struct CardRect: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var midX: Double { x + width / 2 }
    var midY: Double { y + height / 2 }
    var maxX: Double { x + width }
    var maxY: Double { y + height }

    func intersects(_ other: CardRect) -> Bool {
        x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
    }
}

/// Une ligne d'eau : deux sinus, le second plus court et plus faible.
struct FeltWave: Equatable {
    let baseline: Double
    let amplitude: Double
    let wavelength: Double
    let phase: Double

    /// Le plus loin que la ligne s'écarte de `baseline`.
    var reach: Double { amplitude * 1.22 }

    func y(at x: Double) -> Double {
        baseline
            + sin(x / wavelength + phase) * amplitude
            + sin(x / (wavelength * 0.47) + phase * 2) * amplitude * 0.22
    }
}

enum FeltWaves {
    static let count = 7
    /// La goutte flotte derrière les vagues de rang 3 et plus.
    static let firstInFront = 3

    private static let firstBaseline = 700.0
    private static let spacing = 60.0
    /// Un jour à l'objectif monte de 30 et gonfle de 32 ; un jour sans prise
    /// garde 6 : une vague presque plate, jamais un trou.
    private static let rise = 30.0
    private static let calm = 6.0
    private static let swell = 32.0

    /// La part d'objectif atteinte, de 0 à 1. Sans objectif, 0.
    static func share(amountMl: Double, targetMl: Double) -> Double {
        guard targetMl > 0, amountMl.isFinite else { return 0 }
        return min(max(amountMl / targetMl, 0), 1)
    }

    /// Les parts des 7 derniers jours, aujourd'hui en dernier. Un jour absent
    /// du journal vaut 0.
    static func shares(history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> [Double] {
        let past = (1..<count).reversed().map { offset -> Double in
            guard let day = DayMath.day(-offset, after: today.date, calendar: calendar),
                  let entry = history.last(where: { calendar.isDate($0.date, inSameDayAs: day) }) else { return 0 }
            return share(amountMl: entry.amountMl, targetMl: entry.targetMl)
        }
        return past + [share(amountMl: today.amountMl, targetMl: today.targetMl)]
    }

    /// Sept vagues, quel que soit le nombre de parts reçues : les plus
    /// anciennes manquantes valent 0, les parts en trop sont ignorées.
    static func waves(shares: [Double]) -> [FeltWave] {
        let recent = shares.suffix(count)
        let padded = Array(repeating: 0, count: count - recent.count) + recent
        return padded.enumerated().map { index, share in
            let bounded = min(max(share, 0), 1)
            return FeltWave(baseline: firstBaseline + Double(index) * spacing - bounded * rise,
                            amplitude: calm + bounded * swell,
                            wavelength: 95 + Double(index) * 17,
                            phase: Double(index) * 1.9 + 0.6)
        }
    }

    /// Le point le plus haut que la vague de rang `index` peut atteindre, un
    /// jour à l'objectif : rien d'important ne se pose plus bas.
    static func highestCrest(_ index: Int) -> Double {
        firstBaseline + Double(index) * spacing - rise - (calm + swell) * 1.22
    }
}
```

- [ ] **Step 4: Écrire la scène**

`HydroBarCore/MilestoneScene.swift` :

```swift
//
//  MilestoneScene.swift
//  HydroBarCore
//
//  Où se posent le chiffre, la goutte et l'astre d'une carte de jalon (spec
//  Cartes en feutrine § 1.2). Le chiffre s'arrête au-dessus de la plus haute
//  vague possible et ne touche pas la goutte ; le sourire reste au-dessus de
//  la première vague qui passe devant elle. Pur, vérifié par les tests.
//

import Foundation

struct MilestoneScene: Equatable {
    struct Star: Equatable {
        let x: Double
        let y: Double
        let radius: Double
    }

    /// Cadre du chiffre (ou de l'anneau) : ses proportions sont celles de l'image.
    let numeral: CardRect
    let mascot: CardRect
    /// `nil` pour le premier anneau.
    let star: Star?
    let isNight: Bool

    /// Inclinaison de la goutte, dans le sens des aiguilles d'une montre.
    static let mascotTilt = 8.0
    /// Largeur sur hauteur de l'image de la goutte.
    static let mascotAspect = 644.0 / 916.0
    /// Bas du sourire, en part de la hauteur de l'image (mesuré : 0,871).
    static let smileBottom = 0.88
}

extension Milestone {
    /// Le nom de l'image du chiffre : `FeltNumeral1` (l'anneau), `FeltNumeral7`…
    var numeralAsset: String { "FeltNumeral\(requiredDays ?? 1)" }

    var scene: MilestoneScene {
        switch self {
        case .firstRing:
            MilestoneScene(numeral: CardRect(x: 56, y: 88, width: 520, height: 520),
                           mascot: Self.mascot(x: 634), star: nil, isNight: false)
        case .days7:
            MilestoneScene(numeral: CardRect(x: 80, y: 92, width: 374, height: 516),
                           mascot: Self.mascot(x: 600), star: .init(x: 850, y: 190, radius: 120), isNight: false)
        case .days30:
            MilestoneScene(numeral: CardRect(x: 52, y: 196, width: 640, height: 412),
                           mascot: Self.mascot(x: 690), star: .init(x: 905, y: 150, radius: 92), isNight: false)
        case .days100:
            MilestoneScene(numeral: CardRect(x: 44, y: 206, width: 690, height: 350),
                           mascot: Self.mascot(x: 706), star: .init(x: 905, y: 150, radius: 92), isNight: false)
        case .days365:
            MilestoneScene(numeral: CardRect(x: 40, y: 224, width: 700, height: 306),
                           mascot: Self.mascot(x: 706), star: .init(x: 905, y: 150, radius: 92), isNight: true)
        }
    }

    private static func mascot(x: Double) -> CardRect {
        let height = 500.0
        let top = FeltWaves.highestCrest(FeltWaves.firstInFront) - height * MilestoneScene.smileBottom
        return CardRect(x: x, y: top, width: height * MilestoneScene.mascotAspect, height: height)
    }
}
```

- [ ] **Step 5: GREEN et commit**

Run: `suite FeltWavesTests`, `suite MilestoneSceneTests`, puis `vert`.
Expected: `TEST SUCCEEDED` deux fois, puis VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarCore/FeltWaves.swift src/HydroBar/HydroBarCore/MilestoneScene.swift src/HydroBar/HydroBarTests/FeltWavesTests.swift && git commit -m "Cartes : sept vagues tirées des sept derniers jours, chiffre et sourire jamais masqués

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 3: Calendrier de gouttes (Core)

**Files:**
- Create: `HydroBarCore/MonthDrops.swift`
- Test: `HydroBarTests/MonthDropsTests.swift` (nouveau)

**Interfaces:**
- Consumes: `FeltWaves.share(amountMl:targetMl:)`, `CardRect`, `MilestoneScene.mascotAspect` (Task 2), `DayMath.day(_:after:calendar:)`
- Produces: `MonthDrops` : `Level` = `empty | partial(Double) | reached` ; `Drop(day:row:column:level:)` ; `rowCount: Int`, `drops: [Drop]` ; `make(month:history:today:calendar:) -> MonthDrops` ; `rowPitch`, `radius`, `frame(of: Drop) -> CardRect`, `mascotFrame: CardRect?`

- [ ] **Step 1: Écrire les tests**

`HydroBarTests/MonthDropsTests.swift` :

```swift
//
//  MonthDropsTests.swift
//  HydroBarTests
//
//  Le calendrier de gouttes du bilan du mois (spec Cartes en feutrine § 1.4) :
//  28 à 31 jours, semaine du lundi ou du dimanche, six semaines, jours à
//  venir, changement d'heure.
//

import Foundation
import Testing
@testable import HydroBar

private func paris(firstWeekday: Int = 2) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    calendar.firstWeekday = firstWeekday
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    paris().date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

/// Le mois entier est passé : `today` est loin après.
private func month(_ year: Int, _ month: Int, history: [HistoryEntry] = [], firstWeekday: Int = 2) -> MonthDrops {
    MonthDrops.make(month: date(year, month, 1), history: history,
                    today: .init(date: date(year + 1, month, 1), amountMl: 0, targetMl: 2000),
                    calendar: paris(firstWeekday: firstWeekday))
}

@Suite struct MonthDropsTests {
    @Test func everyDayOfTheMonthHasItsDrop() {
        #expect(month(2027, 2).drops.count == 28)
        #expect(month(2028, 2).drops.count == 29)
        #expect(month(2026, 11).drops.count == 30)
        #expect(month(2026, 12).drops.map(\.day) == Array(1...31))
    }

    @Test func daysSitUnderTheirWeekday() {
        // Le 1er décembre 2026 est un mardi.
        let monday = month(2026, 12)
        #expect(monday.drops.first?.column == 1)
        #expect(monday.rowCount == 5)
        let sunday = month(2026, 12, firstWeekday: 1)
        #expect(sunday.drops.first?.column == 2)
        #expect(sunday.drops[4].column == 6)
        #expect(sunday.drops[5].column == 0)
        #expect(sunday.drops[5].row == 1)
    }

    @Test func fourAndSixWeeksFit() {
        // Février 2027 commence un lundi : quatre semaines pile.
        #expect(month(2027, 2).rowCount == 4)
        // Août 2026 commence un samedi : six semaines.
        let six = month(2026, 8)
        #expect(six.rowCount == 6)
        #expect(six.radius < month(2026, 12).radius)
        for drops in [month(2027, 2), month(2026, 12), six] {
            for drop in drops.drops {
                let frame = drops.frame(of: drop)
                #expect(frame.x >= 0 && frame.maxX <= FeltCard.width)
                #expect(frame.y >= 230 && frame.maxY <= 870)
            }
        }
    }

    @Test func comingDaysAreNotDrawnAndTodayIsLive() {
        let history = [HistoryEntry(date: date(2026, 12, 1), amountMl: 2000, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 3), amountMl: 500, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 4), amountMl: 100, targetMl: 2000),
                       HistoryEntry(date: date(2026, 11, 2), amountMl: 2000, targetMl: 2000)]
        let drops = MonthDrops.make(month: date(2026, 12, 1), history: history,
                                    today: .init(date: date(2026, 12, 4, 15), amountMl: 1500, targetMl: 2000),
                                    calendar: paris())
        #expect(drops.drops.map(\.level) == [.reached, .empty, .partial(0.25), .partial(0.75)])
        // Les semaines sont celles du mois entier : le calendrier ne saute pas.
        #expect(drops.rowCount == 5)
    }

    @Test func aGoalOfZeroGivesAnEmptyDrop() {
        let drops = month(2026, 12, history: [HistoryEntry(date: date(2026, 12, 1), amountMl: 500, targetMl: 0)])
        #expect(drops.drops.first?.level == .empty)
    }

    /// Mars et octobre 2026 changent d'heure : 31 jours, chacun à sa place.
    @Test(arguments: [3, 10])
    func aClockChangeKeepsEveryDay(number: Int) {
        let history = (1...31).map { HistoryEntry(date: date(2026, number, $0), amountMl: Double($0) * 10, targetMl: 1000) }
        let drops = month(2026, number, history: history)
        #expect(drops.drops.map(\.level) == (1...31).map { .partial(Double($0) * 10 / 1000) })
    }

    @Test func theMascotLeavesItsPlaceToTheDays() {
        // Décembre 2026 finit un jeudi : la place est libre.
        #expect(month(2026, 12).mascotFrame != nil)
        // Octobre 2026 finit un samedi, sous la goutte.
        #expect(month(2026, 10).mascotFrame == nil)
        // Six semaines : la dernière n'a qu'un ou deux jours.
        #expect(month(2026, 8).mascotFrame != nil)
        for number in 1...12 {
            let drops = month(2026, number)
            guard let mascot = drops.mascotFrame else { continue }
            #expect(drops.drops.allSatisfy { !drops.frame(of: $0).intersects(mascot) })
        }
    }
}
```

- [ ] **Step 2: Les voir échouer**

Run: `suite MonthDropsTests`
Expected: `error: cannot find type 'MonthDrops' in scope`, `TEST FAILED`.

- [ ] **Step 3: Écrire le calendrier**

`HydroBarCore/MonthDrops.swift` :

```swift
//
//  MonthDrops.swift
//  HydroBarCore
//
//  Le calendrier de gouttes du bilan du mois (spec Cartes en feutrine § 1.4) :
//  une goutte par jour écoulé, rangée sous son jour de semaine. Les jours à
//  venir n'y sont pas. Cases et places sont dans le repère des cartes. Pur.
//

import Foundation

struct MonthDrops: Equatable {
    enum Level: Equatable {
        /// Aucune prise.
        case empty
        /// Part de l'objectif, entre 0 et 1 exclus.
        case partial(Double)
        case reached
    }

    struct Drop: Equatable, Identifiable {
        let day: Int
        let row: Int
        let column: Int
        let level: Level
        var id: Int { day }
    }

    /// Semaines du mois entier : le calendrier ne bouge pas d'un jour à l'autre.
    let rowCount: Int
    let drops: [Drop]

    /// - Parameter month: une date quelconque du mois.
    static func make(month: Date, history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> MonthDrops {
        guard let first = calendar.dateInterval(of: .month, for: month)?.start,
              let dayCount = calendar.range(of: .day, in: .month, for: first)?.count
        else { return MonthDrops(rowCount: 0, drops: []) }
        let leading = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let todayStart = calendar.startOfDay(for: today.date)
        var byDay: [Date: HistoryEntry] = [:]
        for entry in history where calendar.isDate(entry.date, equalTo: first, toGranularity: .month) {
            byDay[calendar.startOfDay(for: entry.date)] = entry
        }

        let drops = (0..<dayCount).compactMap { offset -> Drop? in
            guard let date = DayMath.day(offset, after: first, calendar: calendar), date <= todayStart else { return nil }
            let share: Double
            if date == todayStart {
                // La journée en cours fait foi plutôt que son entrée d'historique.
                share = FeltWaves.share(amountMl: today.amountMl, targetMl: today.targetMl)
            } else if let entry = byDay[date] {
                share = FeltWaves.share(amountMl: entry.amountMl, targetMl: entry.targetMl)
            } else {
                share = 0
            }
            let level: Level = share <= 0 ? .empty : (share >= 1 ? .reached : .partial(share))
            return Drop(day: offset + 1, row: (leading + offset) / 7, column: (leading + offset) % 7, level: level)
        }
        return MonthDrops(rowCount: (leading + dayCount + 6) / 7, drops: drops)
    }

    // MARK: - Places

    private static let top = 240.0
    private static let height = 620.0
    private static let widestPitch = 124.0
    private static let firstColumn = 122.0
    private static let columnPitch = 139.0

    /// Hauteur d'une semaine : six semaines se serrent, rien n'est rogné.
    var rowPitch: Double { min(Self.widestPitch, Self.height / Double(max(rowCount, 1))) }

    /// Rayon du ventre d'une goutte, haute de 2,75 rayons.
    var radius: Double { rowPitch * 0.335 }

    /// Le cadre d'une goutte.
    func frame(of drop: Drop) -> CardRect {
        let height = radius * 2.75
        return CardRect(x: Self.firstColumn + Double(drop.column) * Self.columnPitch - radius,
                      y: Self.top + (Double(drop.row) + 0.5) * rowPitch - height / 2,
                      width: radius * 2, height: height)
    }

    /// La goutte de l'icône, en bas à droite, à la place des derniers jours de
    /// la dernière semaine. `nil` quand ces jours sont dessinés.
    var mascotFrame: CardRect? {
        let height = 410.0
        let y = Self.top + Double(max(rowCount, 5) - 1) * rowPitch + 8
        let frame = CardRect(x: 752, y: y, width: height * MilestoneScene.mascotAspect, height: height)
        return drops.contains { self.frame(of: $0).intersects(frame) } ? nil : frame
    }
}
```

- [ ] **Step 4: GREEN et commit**

Run: `suite MonthDropsTests`, puis `vert`.
Expected: `TEST SUCCEEDED`, puis VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarCore/MonthDrops.swift src/HydroBar/HydroBarTests/MonthDropsTests.swift && git commit -m "Bilan du mois : une goutte par jour écoulé, sous son jour de semaine

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 4: Matière et carte de jalon (SwiftUI)

**Files:**
- Create: `HydroBarUI/FeltKit.swift`, `HydroBarUI/MilestoneCard.swift`
- Modify: `HydroBarShared/HydrationManager+Streak.swift`
- Test: `HydroBarTests/ShareCardTests.swift` (nouveau)

**Interfaces:**
- Consumes: Tasks 1 et 2 ; `BrandFonts.display(_:weight:relativeTo:)`, `BrandFonts.text(_:weight:relativeTo:)` (HydroBarBrand, iPhone seulement) ; `Milestone.title`, `.subtitle` (`StreakText.swift`) ; `HydrationManager.todayForStats`, `.historyEntries`
- Produces: `FeltCard.size: CGSize`, `CardRect.cgRect: CGRect`, `FeltColor`, `CardFont.display(_:)`, `CardFont.text(_:)`, `FeltPiece(path:color:shadowRadius:shadowOffset:)`, `FeltCutout(asset:color:)`, `FeltStitch(path:color:width:)`, `FeltMascot(frame: CardRect)`, `FeltWaveView(wave:color:stitch:)`
- Produces: `@MainActor FeltCardRenderer.image(_ card: some View) -> CGImage?`
- Produces: `MilestoneCard(milestone: Milestone, shares: [Double])` ; `HydrationManager.weekShares() -> [Double]`

- [ ] **Step 1: Écrire les tests de rendu**

`HydroBarTests/ShareCardTests.swift` :

```swift
//
//  ShareCardTests.swift
//  HydroBarTests
//
//  Les cartes de partage en image (spec Cartes en feutrine § 1.5 et 5) :
//  1 080 × 1 350 et opaques. Avec `TEST_RUNNER_HB_CARDS_DIR=<dossier>`,
//  chaque carte s'écrit aussi en PNG pour la relecture à l'œil (polices du Mac).
//

import AppKit
import Foundation
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct ShareCardTests {
    private static let week = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]

    private func check(_ card: some View, _ name: String) throws {
        let image = try #require(FeltCardRenderer.image(card))
        #expect(image.width == 1080)
        #expect(image.height == 1350)
        #expect([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo), "\(name) : canal alpha")
        guard let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] else { return }
        let url = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let data = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
        try data.write(to: url.appendingPathComponent("\(name).png"))
    }

    @Test(arguments: Milestone.allCases)
    func milestoneCardsAreOpaqueAndFullSize(milestone: Milestone) throws {
        try check(MilestoneCard(milestone: milestone, shares: Self.week), "milestone-\(milestone.rawValue)")
    }

    @Test func emptyAndFullWeeksRender() throws {
        try check(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
        try check(MilestoneCard(milestone: .days7, shares: Array(repeating: 1, count: 7)), "milestone-full-week")
    }
}
```

- [ ] **Step 2: Les voir échouer**

Run: `suite ShareCardTests`
Expected: `error: cannot find 'FeltCardRenderer' in scope`, `error: cannot find 'MilestoneCard' in scope`, `TEST FAILED`.

- [ ] **Step 3: Écrire la matière**

`HydroBarUI/FeltKit.swift` :

```swift
//
//  FeltKit.swift
//  HydroBar
//
//  La matière des cartes de partage (spec Cartes en feutrine § 1.1 et 1.5) :
//  aplats, trame de feutrine, coutures et ombre courte. Les images viennent
//  de CardAssets.xcassets, préparées par src/marketing/render-cards.cjs.
//  Ni filtre calculé ni shader : `ImageRenderer` rend tout.
//

import SwiftUI

extension FeltCard {
    static let size = CGSize(width: width, height: height)
}

extension CardRect {
    var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}

enum FeltColor {
    static let cream = hex(0xFBF3E1)
    static let navy = hex(0x143A8C)
    static let night = hex(0x27306F)
    static let orange = hex(0xF2703F)
    static let yellow = hex(0xFFCF5C)
    static let paleBlue = hex(0xA9DCF0)
    static let water = hex(0x1C67D0)
    static let caption = hex(0xBFE2FF)
    static let goalLine = hex(0xFFB48F)
    static let paleStitch = hex(0xE9F9FF)
    static let blueStitch = hex(0x8FD0F7)
    static let starlight = hex(0xFFE9A8)
    static let shadow = hex(0x050D29)
    /// Du plus ancien jour (bleu clair) à aujourd'hui (bleu nuit).
    static let waves = [0x9FDCF2, 0x74C6EE, 0x4AA9EA, 0x2B87E3, 0x1C67D0, 0x174DB0, 0x143A8C].map(hex)

    static func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

/// Les polices des cartes. Taille fixe : une image partagée ignore Dynamic
/// Type. Les polices du site ne sont que dans l'app iPhone ; le Mac prend la
/// police système arrondie.
enum CardFont {
    static func display(_ size: CGFloat) -> Font {
        #if os(iOS)
        BrandFonts.display(size, weight: .heavy, relativeTo: .largeTitle)
        #else
        .system(size: size, weight: .heavy, design: .rounded)
        #endif
    }

    static func text(_ size: CGFloat) -> Font {
        #if os(iOS)
        BrandFonts.text(size, weight: .semibold, relativeTo: .body)
        #else
        .system(size: size, weight: .semibold, design: .rounded)
        #endif
    }
}

/// Une pièce de feutrine : l'aplat, la trame multipliée, l'ombre courte.
struct FeltPiece: View {
    let path: Path
    let color: Color
    var shadowRadius: CGFloat = 12
    var shadowOffset: CGFloat = -5

    var body: some View {
        ZStack {
            path.fill(color)
            path.fill(ImagePaint(image: Image("FeltTile"))).blendMode(.multiply)
        }
        .compositingGroup()
        .shadow(color: FeltColor.shadow.opacity(shadowRadius > 0 ? 0.5 : 0), radius: shadowRadius, y: shadowOffset)
    }
}

/// Une image découpée dans la feutrine (chiffre, anneau), teintée puis tramée.
struct FeltCutout: View {
    let asset: String
    let color: Color

    var body: some View {
        ZStack {
            color
            Rectangle().fill(ImagePaint(image: Image("FeltTile"))).blendMode(.multiply)
        }
        .compositingGroup()
        .mask { Image(asset).resizable() }
        .shadow(color: FeltColor.shadow.opacity(0.4), radius: 14, y: 6)
    }
}

/// Une couture en pointillés.
struct FeltStitch: View {
    let path: Path
    let color: Color
    var width: CGFloat = 5

    var body: some View {
        path.stroke(color.opacity(0.9), style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [24, 17]))
    }
}

/// La goutte de l'icône, penchée, avec son ombre.
struct FeltMascot: View {
    let frame: CardRect

    var body: some View {
        Image("FeltDrop")
            .resizable()
            .interpolation(.high)
            .frame(width: frame.width, height: frame.height)
            .rotationEffect(.degrees(MilestoneScene.mascotTilt))
            .shadow(color: FeltColor.shadow.opacity(0.5), radius: 14, y: 14)
            .position(x: frame.midX, y: frame.midY)
    }
}

extension FeltWave {
    /// La ligne d'eau, d'un bord à l'autre de la carte, débordement compris.
    func line(offset: Double = 0) -> Path {
        Path { path in
            for x in stride(from: -40.0, through: FeltCard.width + 40, by: 20) {
                let point = CGPoint(x: x, y: y(at: x) + offset)
                if path.isEmpty { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }

    /// La ligne d'eau, remplie jusqu'au bas de la carte.
    var body: Path {
        var path = line()
        path.addLine(to: CGPoint(x: FeltCard.width + 40, y: FeltCard.height + 40))
        path.addLine(to: CGPoint(x: -40, y: FeltCard.height + 40))
        path.closeSubpath()
        return path
    }
}

/// Une vague et sa couture.
struct FeltWaveView: View {
    let wave: FeltWave
    let color: Color
    let stitch: Color

    var body: some View {
        FeltPiece(path: wave.body, color: color)
        FeltStitch(path: wave.line(offset: 24), color: stitch)
    }
}

/// Rend une carte en image : 1 080 × 1 350, opaque, à l'identique partout.
@MainActor
enum FeltCardRenderer {
    static func image(_ card: some View) -> CGImage? {
        let renderer = ImageRenderer(content: card
            .frame(width: FeltCard.width, height: FeltCard.height)
            .clipped()
            .environment(\.dynamicTypeSize, .large)
            .environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.cgImage
    }
}
```

- [ ] **Step 4: Écrire la carte**

`HydroBarUI/MilestoneCard.swift` :

```swift
//
//  MilestoneCard.swift
//  HydroBar
//
//  La carte d'un jalon (spec Cartes en feutrine § 1.2 et 1.3) : le ciel, un
//  astre, le chiffre, sept vagues tirées des sept derniers jours, la goutte et
//  la phrase. Aucune quantité, et jamais la raison d'usage. Rendue en image
//  par `FeltCardRenderer`, et montrée telle quelle par `MilestoneOverlay`.
//

import SwiftUI

struct MilestoneCard: View {
    let milestone: Milestone
    /// Les parts des 7 derniers jours (`FeltWaves.shares`).
    let shares: [Double]

    private var scene: MilestoneScene { milestone.scene }

    var body: some View {
        let waves = FeltWaves.waves(shares: shares)
        ZStack {
            FeltPiece(path: Path(CGRect(origin: .zero, size: FeltCard.size)), color: palette.sky, shadowRadius: 0)
            if scene.isNight { stars }
            if let star = scene.star { sun(star) }
            FeltCutout(asset: milestone.numeralAsset, color: FeltColor.cream)
                .frame(width: scene.numeral.width, height: scene.numeral.height)
                .position(x: scene.numeral.midX, y: scene.numeral.midY)
            if milestone == .firstRing {
                // L'anneau est cousu sur sa ligne médiane.
                FeltStitch(path: Path(ellipseIn: scene.numeral.cgRect.insetBy(dx: 55, dy: 55)), color: FeltColor.water)
            }
            ForEach(Array(waves.enumerated()), id: \.offset) { index, wave in
                if index == FeltWaves.firstInFront { FeltMascot(frame: scene.mascot) }
                FeltWaveView(wave: wave, color: FeltColor.waves[index],
                             stitch: index < FeltWaves.firstInFront ? FeltColor.paleStitch : FeltColor.blueStitch)
            }
            words
        }
    }

    // MARK: - Ciel

    private var palette: (sky: Color, sun: Color, stitch: Color) {
        switch milestone {
        case .firstRing: (FeltColor.hex(0xF9B9A6), FeltColor.cream, FeltColor.orange)
        case .days7: (FeltColor.hex(0xF79A63), FeltColor.hex(0xFFD667), FeltColor.hex(0xFFF1BD))
        case .days30: (FeltColor.hex(0x8FD3B6), FeltColor.cream, FeltColor.hex(0x4BAE8A))
        case .days100: (FeltColor.yellow, FeltColor.orange, FeltColor.hex(0xFFD9C2))
        case .days365: (FeltColor.night, FeltColor.starlight, FeltColor.hex(0xD9B650))
        }
    }

    private func sun(_ star: MilestoneScene.Star) -> some View {
        let disc = CGRect(x: star.x - star.radius, y: star.y - star.radius, width: star.radius * 2, height: star.radius * 2)
        return ZStack {
            FeltPiece(path: Path(ellipseIn: disc), color: palette.sun)
            FeltStitch(path: Path(ellipseIn: disc.insetBy(dx: 22, dy: 22)), color: palette.stitch)
        }
    }

    /// Cinq étoiles à quatre branches, à l'écart du chiffre et de la lune.
    private var stars: some View {
        let centers: [CGPoint] = [CGPoint(x: 90, y: 90), CGPoint(x: 330, y: 64), CGPoint(x: 560, y: 116),
                                  CGPoint(x: 724, y: 70), CGPoint(x: 1010, y: 330)]
        let path = Path { path in
            for center in centers {
                for step in 0..<8 {
                    let angle = Double(step) * .pi / 4 - .pi / 2
                    let radius = step.isMultiple(of: 2) ? 22.0 : 8.5
                    let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
            }
        }
        return path.fill(FeltColor.starlight)
            .overlay { path.stroke(FeltColor.starlight, style: StrokeStyle(lineWidth: 6, lineJoin: .round)) }
    }

    // MARK: - Textes

    /// Sous un chiffre, « jours réguliers » ; sous l'anneau, le titre entier.
    private var headline: String {
        milestone.requiredDays == nil
            ? milestone.title
            : String(localized: "regular days", comment: "Caption under the big streak number")
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Spacer(minLength: 0)
            // Un titre long rétrécit, puis passe sur deux lignes : jamais coupé.
            ViewThatFits(in: .horizontal) {
                Text(verbatim: headline).font(CardFont.display(104)).tracking(-3).lineLimit(1).fixedSize()
                Text(verbatim: headline).font(CardFont.display(84)).tracking(-2).lineLimit(1).fixedSize()
                Text(verbatim: headline).font(CardFont.display(68)).tracking(-1).lineLimit(2).minimumScaleFactor(0.6)
            }
            .foregroundStyle(FeltColor.cream)
            HStack(alignment: .lastTextBaseline, spacing: 24) {
                Text(verbatim: milestone.subtitle)
                    .font(CardFont.text(36))
                    .foregroundStyle(FeltColor.caption)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Text(verbatim: "HydroBar").font(CardFont.display(36)).foregroundStyle(FeltColor.cream).fixedSize()
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 72)
        .padding(.bottom, 62)
        .frame(width: FeltCard.width, height: FeltCard.height, alignment: .bottomLeading)
    }
}
```

- [ ] **Step 5: Lire les sept derniers jours**

`HydroBarShared/HydrationManager+Streak.swift` :

```diff
@@ func refreshStreak(now: Date = Date()) @@
                           hasData: !historyEntries.isEmpty || currentMl > 0)
     }
 
+    /// Les parts d'objectif des 7 derniers jours, pour les vagues d'une carte de jalon.
+    func weekShares() -> [Double] {
+        FeltWaves.shares(history: historyEntries, today: todayForStats, calendar: .current)
+    }
+
     func setShowStreak(_ visible: Bool) {
         showStreak = visible
         syncToAppGroup()
```

- [ ] **Step 6: Regarder les cartes**

```bash
TEST_RUNNER_HB_CARDS_DIR="$PWD/build/cards-mac" suite ShareCardTests
sips -g pixelWidth -g pixelHeight -g hasAlpha build/cards-mac/milestone-days7.png
```

Expected: `TEST SUCCEEDED`, sept PNG dans `build/cards-mac`, 1080 × 1350, `hasAlpha: no`. Ouvrir les sept images à côté de `docs/superpowers/specs/assets/2026-12-22-cartes-feutrine.jpg` : ciel et astre de chaque jalon, chiffre entier, sourire visible, sept vagues cousues, titre et phrase non coupés. La police est celle du Mac : normal, celles du site ne sont que dans l'app iPhone.

- [ ] **Step 7: GREEN et commit**

Run: `vert`
Expected: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarUI/FeltKit.swift src/HydroBar/HydroBarUI/MilestoneCard.swift src/HydroBar/HydroBarShared/HydrationManager+Streak.swift src/HydroBar/HydroBarTests/ShareCardTests.swift && git commit -m "Carte de jalon en feutrine : ciel, chiffre, vagues des sept jours et goutte

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 5: Bilan du mois en feutrine, iPhone et Mac

**Files:**
- Create: `HydroBarUI/MonthlyRecapCard.swift`
- Modify (réécrit): `HydroBarUI/YearAndMonthViews.swift`
- Modify: `HydroBarBrand/BrandPalette.swift` (deux couleurs devenues inutiles)
- Test: `HydroBarTests/ShareCardTests.swift`

**Interfaces:**
- Consumes: Tasks 3 et 4 ; `HydrationStats.MonthSummary` (`month`, `averageMl`, `goalDays`, `trackedDays`, `bestDay: HistoryEntry?`), `HydrationManager.monthlySummaries`, `.displayValue(for:)`, `.showStreak`, `.currentStreak`, `.drinkName(_:)`, `.drink(withID:)`, `DrinkBreakdown.slices/shareParts/percentText`
- Produces: `MonthlyRecap` (`Equatable` : `monthName`, `drops`, `average`, `averageCaption`, `goalLine`, `drinksLine: String?`, `streakLine: String?`, `spoken`), `MonthlyRecap.monthName(_:locale:timeZone:) -> String`, `MonthlyRecapCard(recap:)`, `HydrationManager.monthlyRecap(_: HydrationStats.MonthSummary) -> MonthlyRecap`
- Inchangé : `MonthlyRecapView(manager:)`, appelée par le tableau de bord

- [ ] **Step 1: Ajouter les tests**

`HydroBarTests/ShareCardTests.swift` :

```diff
@@
 @Suite @MainActor struct ShareCardTests {
     private static let week = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]
 
+    private static let utc: Calendar = {
+        var calendar = Calendar(identifier: .gregorian)
+        calendar.timeZone = TimeZone(identifier: "UTC")!
+        calendar.firstWeekday = 2
+        return calendar
+    }()
+
+    /// Un mois entier : un jour vide, des jours à l'objectif, des jours en partie.
+    private static func recap(month: Int, name: String) -> MonthlyRecap {
+        let first = utc.date(from: DateComponents(year: 2026, month: month, day: 1))!
+        let history = (0..<31).map { offset in
+            HistoryEntry(date: utc.date(byAdding: .day, value: offset, to: first)!,
+                         amountMl: offset == 9 ? 0 : Double(700 + (offset * 370) % 1500), targetMl: 2000)
+        }
+        let later = HydrationStats.Today(date: utc.date(byAdding: .month, value: 2, to: first)!, amountMl: 0, targetMl: 2000)
+        return MonthlyRecap(monthName: name,
+                            drops: .make(month: first, history: history, today: later, calendar: utc),
+                            average: "1,9 L", averageCaption: "par jour en moyenne",
+                            goalLine: "Objectif atteint 11 jours sur 31",
+                            drinksLine: "Eau 80\u{202F}% · Café 15\u{202F}% · Thé 5\u{202F}%",
+                            streakLine: "Série en cours\u{202F}: 14 jours.")
+    }
+
     private func check(_ card: some View, _ name: String) throws {
         let image = try #require(FeltCardRenderer.image(card))
         #expect(image.width == 1080)
@@ @Test func emptyAndFullWeeksRender() throws @@
         try check(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
         try check(MilestoneCard(milestone: .days7, shares: Array(repeating: 1, count: 7)), "milestone-full-week")
     }
+
+    @Test func recapCardsAreOpaqueAndFullSize() throws {
+        try check(MonthlyRecapCard(recap: Self.recap(month: 12, name: "Décembre")), "month-5-weeks")
+        try check(MonthlyRecapCard(recap: Self.recap(month: 8, name: "Août")), "month-6-weeks")
+        try check(MonthlyRecapCard(recap: Self.recap(month: 10, name: "Octobre")), "month-no-mascot")
+    }
+
+    @Test func theMonthNameTakesACapitalAndNoYear() {
+        let december = Self.utc.date(from: DateComponents(year: 2026, month: 12, day: 1))!
+        let utc = Self.utc.timeZone
+        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "fr_FR"), timeZone: utc) == "Décembre")
+        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "de_DE"), timeZone: utc) == "Dezember")
+        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "ja_JP"), timeZone: utc) == "12月")
+    }
+
+    @Test func theRecapIsReadInOneGo() {
+        #expect(Self.recap(month: 12, name: "Décembre").spoken
+                == "Décembre, 1,9 L par jour en moyenne, Objectif atteint 11 jours sur 31")
+    }
 }
```

- [ ] **Step 2: Les voir échouer**

Run: `suite ShareCardTests`
Expected: `error: cannot find type 'MonthlyRecap' in scope`, `TEST FAILED`.

- [ ] **Step 3: Écrire la carte**

`HydroBarUI/MonthlyRecapCard.swift` :

```swift
//
//  MonthlyRecapCard.swift
//  HydroBar
//
//  Le bilan du mois en feutrine (spec Cartes en feutrine § 1.4), iPhone et
//  Mac : le mois, une goutte par jour écoulé, la moyenne, les jours à
//  l'objectif, les boissons et la série. Des valeurs, pas le manager.
//

import SwiftUI

/// Tout ce que la carte dit, prêt à dessiner. `Equatable` : la carte n'est
/// rendue en image que lorsqu'il change.
struct MonthlyRecap: Equatable {
    let monthName: String
    let drops: MonthDrops
    let average: String
    let averageCaption: String
    let goalLine: String
    var drinksLine: String?
    var streakLine: String?

    /// VoiceOver : le mois, la moyenne, les jours atteints.
    var spoken: String { "\(monthName), \(average) \(averageCaption), \(goalLine)" }

    /// « Décembre » : le nom seul du mois, avec sa majuscule de titre.
    static func monthName(_ month: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var style = Date.FormatStyle.dateTime.month(.wide).locale(locale)
        style.timeZone = timeZone
        let name = month.formatted(style)
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }
}

struct MonthlyRecapCard: View {
    let recap: MonthlyRecap

    private static let sea = FeltWave(baseline: 985, amplitude: 16, wavelength: 150, phase: 0.4)

    var body: some View {
        ZStack {
            FeltPiece(path: Path(CGRect(origin: .zero, size: FeltCard.size)), color: FeltColor.yellow, shadowRadius: 0)
            calendar
            if let mascot = recap.drops.mascotFrame { FeltMascot(frame: mascot) }
            FeltWaveView(wave: Self.sea, color: FeltColor.navy, stitch: FeltColor.blueStitch)
            title
            words
        }
    }

    private var title: some View {
        Text(verbatim: recap.monthName)
            .font(CardFont.display(150))
            .tracking(-3)
            .foregroundStyle(FeltColor.navy)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(.horizontal, 66)
            .frame(width: FeltCard.width, height: 170, alignment: .leading)
            .position(x: FeltCard.width / 2, y: 138)
    }

    // MARK: - Calendrier

    /// Trois couches : les orange, les claires, puis l'eau des bleues, coupée
    /// à la part atteinte.
    private var calendar: some View {
        ZStack {
            FeltPiece(path: outline { $0 == .reached }, color: FeltColor.orange, shadowRadius: 8, shadowOffset: 3)
            FeltPiece(path: outline { $0 != .reached }, color: FeltColor.paleBlue, shadowRadius: 8, shadowOffset: 3)
            FeltPiece(path: water, color: FeltColor.water, shadowRadius: 3, shadowOffset: -1)
        }
    }

    private func outline(_ matches: (MonthDrops.Level) -> Bool) -> Path {
        Path { path in
            for drop in recap.drops.drops where matches(drop.level) {
                path.addPath(Self.dropShape(in: recap.drops.frame(of: drop).cgRect))
            }
        }
    }

    private var water: Path {
        Path { path in
            for drop in recap.drops.drops {
                guard case .partial(let share) = drop.level else { continue }
                let frame = recap.drops.frame(of: drop).cgRect
                let level = CGRect(x: frame.minX, y: frame.maxY - frame.height * share,
                                   width: frame.width, height: frame.height * share)
                path.addPath(Self.dropShape(in: frame).intersection(Path(level)))
            }
        }
    }

    /// La goutte des maquettes : un ventre rond, une pointe douce.
    static func dropShape(in frame: CGRect) -> Path {
        let radius = frame.width / 2
        let x = frame.midX
        let y = frame.minY + radius * 1.45
        return Path { path in
            path.move(to: CGPoint(x: x, y: y - radius * 1.45))
            path.addCurve(to: CGPoint(x: x + radius, y: y + radius * 0.3),
                          control1: CGPoint(x: x + radius * 0.35, y: y - radius * 1.1),
                          control2: CGPoint(x: x + radius, y: y - radius * 0.2))
            path.addArc(center: CGPoint(x: x, y: y + radius * 0.3), radius: radius,
                        startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: CGPoint(x: x, y: y - radius * 1.45),
                          control1: CGPoint(x: x - radius, y: y - radius * 0.2),
                          control2: CGPoint(x: x - radius * 0.35, y: y - radius * 1.1))
            path.closeSubpath()
        }
    }

    // MARK: - Textes

    private var words: some View {
        VStack(alignment: .leading, spacing: 6) {
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(verbatim: recap.average).font(CardFont.display(118)).tracking(-4)
                Text(verbatim: recap.averageCaption).font(CardFont.display(46)).tracking(-1)
            }
            .foregroundStyle(FeltColor.cream)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            line(recap.goalLine, color: FeltColor.goalLine)
            if let drinks = recap.drinksLine { line(drinks, color: FeltColor.caption) }
            HStack(alignment: .lastTextBaseline, spacing: 24) {
                if let streak = recap.streakLine { line(streak, color: FeltColor.caption) }
                Spacer(minLength: 0)
                Text(verbatim: "HydroBar").font(CardFont.display(36)).foregroundStyle(FeltColor.cream).fixedSize()
            }
        }
        .padding(.horizontal, 70)
        .padding(.bottom, 50)
        .frame(width: FeltCard.width, height: FeltCard.height, alignment: .bottomLeading)
    }

    private func line(_ text: String, color: Color) -> some View {
        Text(verbatim: text)
            .font(CardFont.text(35))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}
```

- [ ] **Step 4: Réécrire la vue du tableau de bord**

Remplacer tout `HydroBarUI/YearAndMonthViews.swift`. Comparer d'abord `recapDrinksLine` à la version du dépôt : si le lot d'audit l'a retouchée, garder la sienne.

```swift
//
//  YearAndMonthViews.swift
//  HydroBar
//
//  Bilan du mois dans le tableau de bord : l'aperçu est l'image partagée
//  elle-même (`MonthlyRecapCard`), rendue une fois par changement. Le meilleur
//  jour, qui n'est plus sur la carte, se lit dessous. La vue sur l'année est
//  devenue la carte Volume du tableau de bord, sur 1 an.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Bilan du mois

struct MonthlyRecapView: View {
    @ObservedObject var manager: HydrationManager
    @State private var card: CGImage?

    var body: some View {
        if let month = manager.monthlySummaries.last, month.trackedDays > 0 {
            let recap = manager.monthlyRecap(month)
            VStack(alignment: .leading, spacing: Theme.Spacing.title) {
                preview(recap)
                if let best = month.bestDay { bestDay(best) }
                if let card {
                    HStack(spacing: Theme.Spacing.title) { actions(card) }
                        .controlSize(.small)
                        #if os(iOS)
                        .tint(Brand.labelOnDark)
                        #endif
                }
            }
            .task(id: recap) { await render(recap) }
        }
    }

    /// Lue d'un bloc par VoiceOver : le mois, la moyenne, les jours atteints.
    private func preview(_ recap: MonthlyRecap) -> some View {
        #if os(iOS)
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        #else
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card)
        #endif
        return Group {
            if let card {
                Image(decorative: card, scale: 1).resizable()
            } else {
                FeltColor.yellow
            }
        }
        .aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
        .clipShape(shape)
        .frame(maxWidth: .infinity)
        #if os(iOS)
        .shadow(color: .black.opacity(0.14), radius: 25, y: 24)
        #endif
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: recap.spoken))
        .accessibilityAddTraits(.isImage)
    }

    private func bestDay(_ best: HistoryEntry) -> some View {
        Text(String(format: String(localized: "Best day: %@, %@",
                                   comment: "Monthly recap; %1$@ is a date, %2$@ an amount"),
                    best.date.formatted(.dateTime.day().month(.abbreviated)),
                    manager.displayValue(for: best.amountMl)))
            #if os(iOS)
            .font(StatsFont.callout)
            .foregroundStyle(Brand.labelOnDark2)
            #else
            .font(Theme.Font.callout)
            .foregroundColor(.secondary)
            #endif
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func actions(_ card: CGImage) -> some View {
        let image = Image(decorative: card, scale: 1)
        ShareLink(item: image,
                  preview: SharePreview(String(localized: "My month with HydroBar",
                                               comment: "Share preview title of the monthly recap"),
                                        image: image)) {
            Label(String(localized: "Share", comment: "Share the monthly recap image"),
                  systemImage: "square.and.arrow.up")
        }
        #if os(macOS)
        Button {
            // 540 × 675 points à deux pixels par point : l'image garde ses 1 080 × 1 350 pixels.
            let copy = NSImage(cgImage: card, size: NSSize(width: card.width / 2, height: card.height / 2))
            NSPasteboard.general.clearContents()
            NSPasteboard.general.writeObjects([copy])
        } label: {
            Label(String(localized: "Copy Image", comment: "Copy the monthly recap image"),
                  systemImage: "doc.on.doc")
        }
        #endif
    }

    /// La première image vient tout de suite ; les suivantes attendent que le
    /// total se pose (« Maintenir pour ajouter » le change 20 fois par seconde).
    private func render(_ recap: MonthlyRecap) async {
        if card != nil {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
        }
        card = FeltCardRenderer.image(MonthlyRecapCard(recap: recap))
    }
}

extension HydrationManager {
    /// Ce que dit la carte du mois : textes traduits, montants dans l'unité choisie.
    func monthlyRecap(_ summary: HydrationStats.MonthSummary) -> MonthlyRecap {
        MonthlyRecap(
            monthName: MonthlyRecap.monthName(summary.month),
            drops: MonthDrops.make(month: summary.month, history: historyEntries, today: todayForStats, calendar: .current),
            average: displayValue(for: summary.averageMl),
            averageCaption: String(localized: "a day on average", comment: "Monthly recap: under the average amount"),
            goalLine: String(localized: "Goal reached \(summary.goalDays) of \(summary.trackedDays) days",
                             comment: "Monthly recap; goal days out of tracked days"),
            drinksLine: recapDrinksLine(month: summary.month),
            streakLine: showStreak && currentStreak > 1
                ? String(localized: "Current streak: \(currentStreak) days.",
                         comment: "Weekly summary streak; the number is the streak length")
                : nil)
    }

    /// « Eau 80 % · Café 15 % · Thé 5 % » en part comptée, `nil` si le mois
    /// n'a vu que de l'eau (même règle que la carte « Boissons »).
    private func recapDrinksLine(month: Date) -> String? {
        let slices = DrinkBreakdown.slices(month: month, events: log.events, calendar: .current)
        let parts = DrinkBreakdown.shareParts(slices)
        guard !parts.isEmpty else { return nil }
        return parts.map { part in
            let name = part.drinkID.map { drinkName(drink(withID: $0)) }
                ?? String(localized: "Others", comment: "Monthly recap drinks line: the drinks beyond the first three")
            // Nom puis part, dans toutes les langues : « Café 15 % ».
            return name + " " + DrinkBreakdown.percentText(part.percent)
        }
        .joined(separator: " · ")
    }
}
```

- [ ] **Step 5: Retirer les couleurs mortes**

Run: `grep -rnE "recapDeep|recapBright" src/HydroBar --include='*.swift'`
Expected: seulement les deux déclarations. Alors, `HydroBarBrand/BrandPalette.swift` :

```diff
@@ enum Brand @@
     static let glassControl = Color.white.opacity(0.14)
     static let labelOnDark = Color.white
     static let labelOnDark2 = Color(red: 201 / 255, green: 214 / 255, blue: 238 / 255)     // #c9d6ee
-    static let recapDeep = Color(red: 0, green: 88 / 255, blue: 196 / 255)                 // #0058c4
-    static let recapBright = Color(red: 10 / 255, green: 108 / 255, blue: 214 / 255)       // #0a6cd6
     static let fill = Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.32)
 
     // Voiles blancs posés sur la vitre sombre. Certains ont la même valeur
```

- [ ] **Step 6: Regarder les cartes**

```bash
TEST_RUNNER_HB_CARDS_DIR="$PWD/build/cards-mac" suite ShareCardTests
```

Expected: `TEST SUCCEEDED`, trois PNG de plus. `month-5-weeks.png` : le 1er décembre 2026 sous le mardi, une goutte claire le 10, des bleues remplies à des hauteurs différentes, la goutte de l'icône en bas à droite. `month-6-weeks.png` : six semaines, rien de rogné, gouttes plus petites. `month-no-mascot.png` : pas de goutte de l'icône, toutes les gouttes visibles.

- [ ] **Step 7: GREEN et commit**

Run: `vert`
Expected: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarUI/MonthlyRecapCard.swift src/HydroBar/HydroBarUI/YearAndMonthViews.swift src/HydroBar/HydroBarBrand/BrandPalette.swift src/HydroBar/HydroBarTests/ShareCardTests.swift && git commit -m "Bilan du mois en feutrine : l'aperçu est l'image partagée, meilleur jour en dessous

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 6: Félicitations plein écran et carte retrouvée dans Série

**Files:**
- Modify (réécrit): `HydroBariOS/MilestoneOverlay.swift`
- Delete: `HydroBariOS/MilestoneShareCard.swift`
- Modify: `HydroBariOS/HydroBariOSApp.swift` (`RootView`), `HydroBariOS/TodayView.swift`, `HydroBariOS/TodayView+Invitations.swift` (`MilestonePresenter`), `HydroBariOS/StreakSheet.swift`
- Modify (par script): `HydroBarShared/Localizable.xcstrings`
- Test: `HydroBarTests/ShareCardTests.swift`

**Interfaces:**
- Consumes: `MilestoneCard`, `FeltCardRenderer`, `HydrationManager.weekShares()` (Task 4) ; `MilestoneTracker.pending`, `.markCelebrated(_:)` ; `UsageReason.recall` ; `CelebrationBurst(trigger:)`, `gatedSensoryFeedback`, `PressableStyle`, `Brand.springy` ; `MilestoneBadge(milestone:earned:size:)`
- Produces: `MilestoneOverlay(milestone:shares:recall:celebrates:onClose:)`, `celebrates` vaut `true` par défaut
- Produces: `TodayView.init(…, presentedMilestone: Binding<Milestone?>, onShowDashboard:)`

Le voile s'arrêtait au bord de la page parce qu'il était posé dans la page du `TabView`. Il est maintenant posé sur le `TabView`, dans `RootView`. `MilestonePresenter` garde son rôle : décider quand.

- [ ] **Step 1: Ajouter le test des chaînes**

`HydroBarTests/ShareCardTests.swift` :

```diff
@@ @Test func theRecapIsReadInOneGo() @@
         #expect(Self.recap(month: 12, name: "Décembre").spoken
                 == "Décembre, 1,9 L par jour en moyenne, Objectif atteint 11 jours sur 31")
     }
+
+    @Test(.enabled(if: SourceCatalog.isReadable))
+    func theWordsOfTheCardsAreTranslated() {
+        let strings = SourceCatalog.strings(SourceCatalog.localizable)
+        for key in ["regular days", "a day on average", "Opens the card"] {
+            for language in SourceCatalog.languages {
+                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
+            }
+        }
+    }
 }
```

Run: `suite ShareCardTests`
Expected: `TEST FAILED`, huit échecs « Opens the card [de] » à « [zh-Hans] ».

- [ ] **Step 2: Ajouter la chaîne**

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'JSON'
[
  {"key": "Opens the card", "comment": "VoiceOver hint of an earned milestone in the streak sheet",
   "de": "Öffnet die Karte", "es": "Abre la tarjeta", "fr": "Ouvre la carte", "it": "Apre la scheda",
   "ja": "カードを開きます", "nl": "Opent de kaart", "pt": "Abre o cartão", "zh-Hans": "打开卡片"}
]
JSON
```

Expected: `✓ 1 clé(s) dans src/HydroBar/HydroBarShared/Localizable.xcstrings`. Run: `suite ShareCardTests` → `TEST SUCCEEDED`.

- [ ] **Step 3: Montrer la carte elle-même**

Remplacer tout `HydroBariOS/MilestoneOverlay.swift`, et supprimer l'ancienne carte (`git rm src/HydroBar/HydroBariOS/MilestoneShareCard.swift`) :

```swift
//
//  MilestoneOverlay.swift
//  HydroBariOS
//
//  La carte d'un jalon, en plein écran (spec Cartes en feutrine § 1.6) : elle
//  entre avec un léger rebond, Partager et Fermer dessous. Ce qu'on voit est
//  l'image partagée, rendue une fois. La phrase de rappel de la raison d'usage
//  reste à l'écran, hors de la carte. Rouverte depuis la feuille Série
//  (`celebrates: false`) : ni gerbe, ni haptique, ni annonce.
//  Réduire les animations : fondu seul.
//

import SwiftUI

struct MilestoneOverlay: View {
    let milestone: Milestone
    /// Les parts des 7 derniers jours, lues à l'ouverture.
    let shares: [Double]
    /// Phrase de rappel de la raison d'usage ; `nil` sans raison ou pour « juste voir ».
    let recall: String?
    var celebrates = true
    let onClose: () -> Void

    @State private var card: CGImage?
    @State private var appeared = false
    @State private var burst = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Presque opaque, jusqu'aux bords de l'écran : la carte ne se mêle
            // pas à ce qu'il y a dessous.
            Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.94)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            CelebrationBurst(trigger: burst)
                .frame(width: 900, height: 900)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            VStack(spacing: 18) {
                picture
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.86)
                if let recall {
                    Text(verbatim: recall)
                        .font(BrandFonts.text(16, weight: .medium, relativeTo: .callout))
                        .foregroundStyle(Brand.waterLight)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { buttons }
                    VStack(spacing: 10) { buttons }
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            }
            // Aux plus grandes tailles, le texte laisserait trop peu à la carte.
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .opacity(appeared ? 1 : 0)
        }
        .accessibilityAddTraits(.isModal)
        // Coupé avec « Vibrations » (spec Sensations § 9).
        .gatedSensoryFeedback(.success, trigger: appeared, condition: { _, new in new && celebrates })
        .task { await open() }
    }

    /// La carte, lue d'un bloc par VoiceOver : titre et phrase.
    @ViewBuilder
    private var picture: some View {
        Group {
            if let card {
                Image(decorative: card, scale: 1)
                    .resizable()
                    .aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 14)
            } else {
                Color.clear.aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
            }
        }
        .frame(maxWidth: 420)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(milestone.title). \(milestone.subtitle)"))
        .accessibilityAddTraits(.isImage)
    }

    @ViewBuilder
    private var buttons: some View {
        if let card {
            let image = Image(decorative: card, scale: 1)
            ShareLink(item: image, preview: SharePreview(Text(verbatim: milestone.title), image: image)) {
                Text("Share", comment: "Share a milestone card")
            }
            .buttonStyle(PressableStyle())
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(Capsule().fill(Brand.action))
            .foregroundStyle(.white)
        }
        Button(action: onClose) {
            Text("Close", comment: "Close button for a celebration or a note")
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(Capsule().fill(Brand.glassControl))
        .foregroundStyle(Brand.labelOnDark)
    }

    /// Rend la carte, puis la fait entrer : l'image doit être en place avant
    /// que le rebond commence.
    private func open() async {
        guard card == nil else { return }
        card = FeltCardRenderer.image(MilestoneCard(milestone: milestone, shares: shares))
        await Task.yield()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Brand.springy) { appeared = true }
        guard celebrates else { return }
        if !reduceMotion { burst += 1 }
        AccessibilityNotification.Announcement(
            String(localized: "Milestone reached: \(milestone.title)",
                   comment: "VoiceOver announcement of a milestone")
        ).post()
    }
}
```

- [ ] **Step 4: Présenter au-dessus du pager**

`HydroBariOS/HydroBariOSApp.swift` :

```diff
@@ enum Page: Int, CaseIterable, Hashable @@
     /// l'accueil descendu (spec 2026-12-21 § 2.3, écart 1).
     @State private var opensChallengesAfterOnboarding = false
     @State private var showsChallengeChooser = false
+    /// La carte de jalon à l'écran. `TodayView` décide quand l'ouvrir ; elle
+    /// se dessine ici pour couvrir tout l'écran, zones de sécurité comprises.
+    @State private var presentedMilestone: Milestone?
     /// Le voile de lancement : visible au premier rendu, sauf s'il a déjà
     /// joué dans ce processus ou avec « Réduire les animations ».
     @State private var showsLaunchVeil = !Self.didPlayLaunchVeil && !UIAccessibility.isReduceMotionEnabled
@@ var body: some View @@
         TabView(selection: $page) {
             TodayView(manager: manager, initialSheet: Self.debugInitialSheet,
                       settingsDestination: Self.debugSettingsDestination,
-                      isCovered: showsOnboarding || showsChallengeChooser || page != .today) {
+                      isCovered: showsOnboarding || showsChallengeChooser || page != .today,
+                      presentedMilestone: $presentedMilestone) {
                 withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { page = .dashboard }
             }
             .tag(Page.today)
@@ var body: some View @@
                                             set: { page = Page(rawValue: $0) ?? .today }))
             }
             .background { WallpaperView(style: manager.effectiveWallpaper).ignoresSafeArea() }
+            .overlay { milestoneCard }
             // Vitre sombre partout (spec § 2), quel que soit le réglage du système.
             .preferredColorScheme(.dark)
             // Le style de carte effectif, hérité par les feuilles ; l'accueil,
@@ var body: some View @@
             }
     }
 
+    @ViewBuilder
+    private var milestoneCard: some View {
+        if manager.showStreak, let milestone = presentedMilestone {
+            MilestoneOverlay(milestone: milestone, shares: manager.weekShares(),
+                             recall: manager.usageReason?.recall) {
+                manager.milestones.markCelebrated(milestone)
+                withAnimation(.easeOut(duration: 0.2)) { presentedMilestone = nil }
+            }
+            .id(milestone)
+            .transition(.opacity)
+        }
+    }
+
     /// Pose l'accueil (sous le voile, s'il est encore là) puis lève le voile.
     private func showOnboardingIfNeeded(_ needsOnboarding: Bool) {
         if needsOnboarding && showsLaunchVeil {
```

`HydroBariOS/TodayView.swift` :

```diff
@@ enum InitialSheet { case none, log, settings, streak } @@
     @AppStorage(SupportNudge.shownKey) var supportNudgeShown = false
     @State var showsStreak = false
     @ObservedObject var milestones: MilestoneTracker
-    @State var presentedMilestone: Milestone?
+    /// La carte de jalon à l'écran : `RootView` la dessine au-dessus du pager.
+    @Binding var presentedMilestone: Milestone?
     @State private var didOpenInitialSheet = false
     /// Vrai pendant « Maintenir pour ajouter » : des bulles montent dans l'eau.
     @State private var isHolding = false
@@ enum InitialSheet { case none, log, settings, streak } @@
 
     init(manager: HydrationManager, initialSheet: InitialSheet = .none,
          settingsDestination: SettingsDestination? = nil, isCovered: Bool = false,
+         presentedMilestone: Binding<Milestone?> = .constant(nil),
          onShowDashboard: @escaping () -> Void = {}) {
         self.manager = manager
         self.milestones = manager.milestones
         self.initialSheet = initialSheet
         self.settingsDestination = settingsDestination
         self.isCovered = isCovered
+        _presentedMilestone = presentedMilestone
         self.onShowDashboard = onShowDashboard
         _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
         #if DEBUG
```

`HydroBariOS/TodayView+Invitations.swift` :

```diff
@@ func debugScroll(_ reader: ScrollViewProxy) async @@
     #endif
 }
 
-/// Le médaillon de jalon de la série. La gerbe de l'anneau joue d'abord ; le
-/// médaillon s'ouvre 1,2 s après. Pas de médaillon derrière une feuille, le
-/// verre, l'accueil ou le tableau de bord (`isHidden`) : il s'ouvre au retour.
+/// Quand ouvrir la carte d'un jalon. La gerbe de l'anneau joue d'abord ; la
+/// carte s'ouvre 1,2 s après. Pas de carte derrière une feuille, le verre,
+/// l'accueil ou le tableau de bord (`isHidden`) : elle s'ouvre au retour.
+/// `RootView` la dessine, au-dessus du pager : posée ici, elle s'arrêterait
+/// aux bords de la page.
 struct MilestonePresenter: ViewModifier {
     @ObservedObject var manager: HydrationManager
     @ObservedObject var milestones: MilestoneTracker
@@ struct MilestonePresenter: ViewModifier @@
 
     func body(content: Content) -> some View {
         content
-            .overlay {
-                if manager.showStreak, let milestone = presented {
-                    MilestoneOverlay(milestone: milestone, recall: manager.usageReason?.recall) {
-                        milestones.markCelebrated(milestone)
-                        presented = nil
-                    }
-                    .id(milestone)
-                    .transition(.opacity)
-                }
-            }
             // La tâche suit le jalon en attente, l'interrupteur de la série et
             // ce qui couvre l'écran.
             .task(id: "\(milestones.pending?.rawValue ?? "-")/\(manager.showStreak)/\(isHidden)") {
                 guard milestones.pending != nil else { presented = nil; return }
                 guard !isHidden else { return }
-                // Un médaillon déjà à l'écran n'est jamais remplacé : le suivant
+                // Une carte déjà à l'écran n'est jamais remplacée : la suivante
                 // s'ouvre après sa fermeture, quand `pending` change.
                 guard manager.showStreak, presented == nil else { return }
                 do { try await Task.sleep(for: .seconds(1.2)) } catch { return }
```

- [ ] **Step 5: Rouvrir une carte depuis Série**

`HydroBariOS/StreakSheet.swift` :

```diff
@@ struct StreakSheet: View @@
     @ObservedObject private var milestones: MilestoneTracker
     @Environment(\.dismiss) private var dismiss
     @State private var showsPauseForm = false
+    /// Le jalon dont la carte est rouverte.
+    @State private var reopened: Milestone?
 
     init(manager: HydrationManager) {
         self.manager = manager
@@ var body: some View @@
                     }
                 }
         }
+        .overlay {
+            if let milestone = reopened {
+                MilestoneOverlay(milestone: milestone, shares: manager.weekShares(),
+                                 recall: manager.usageReason?.recall, celebrates: false) {
+                    withAnimation(.easeOut(duration: 0.2)) { reopened = nil }
+                }
+                .transition(.opacity)
+            }
+        }
         .presentationDetents([.large])
         .presentationBackground { WallpaperView(style: manager.effectiveWallpaper) }
         .preferredColorScheme(.dark)
@@ private var milestoneGrid: some View @@
                 .foregroundStyle(Brand.labelOnDark)
             LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                 ForEach(Milestone.allCases, id: \.self) { milestone in
-                    MilestoneBadge(milestone: milestone, earned: earned.contains(milestone), size: 56)
+                    medal(milestone, earned: earned.contains(milestone))
                 }
             }
         }
         .padding(16)
         .cardSurface(.card)
     }
+
+    /// Un médaillon acquis rouvre sa carte, avec Partager ; les autres sont inertes.
+    @ViewBuilder
+    private func medal(_ milestone: Milestone, earned: Bool) -> some View {
+        if earned {
+            Button { reopened = milestone } label: { MilestoneBadge(milestone: milestone, size: 56) }
+                .buttonStyle(PressableStyle())
+                .accessibilityHint(Text("Opens the card", comment: "VoiceOver hint of an earned milestone in the streak sheet"))
+        } else {
+            MilestoneBadge(milestone: milestone, earned: false, size: 56)
+        }
+    }
 }
 
 /// Une pastille des 7 derniers jours. Un jour manqué est un cercle gris,
```

- [ ] **Step 6: Vérifier au simulateur**

```bash
vert
SIM="HydroBar Shots"; APP=build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl list devices | grep -F "$SIM (" || echo "simulateur absent : src/marketing/capture-ios.sh le crée"
xcrun simctl boot "$SIM" 2>/dev/null; xcrun simctl bootstatus "$SIM" -b >/dev/null; xcrun simctl install "$SIM" "$APP"
for m in firstRing days7 days365; do
  xcrun simctl launch --terminate-running-process "$SIM" com.adxcool.HydroBar -hasCompletedOnboarding YES -usageReasonAsked YES -HBSync off -HBDrinks demo -HBMilestone $m
  sleep 6; xcrun simctl io "$SIM" screenshot "build/verif/overlay-$m.png"
done
```

Expected: VERT ; sur les trois captures, le fond sombre va d'un bord à l'autre, barre d'état et bas compris, la carte est entière, Partager et Fermer dessous. Puis à la main : `-HBScreen streak`, toucher un médaillon acquis (sa carte s'ouvre, sans gerbe) et un médaillon grisé (rien).

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBariOS src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarTests/ShareCardTests.swift && git commit -m "Jalon : la carte en plein écran, au-dessus du pager, et rouverte depuis Série

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 7: Relecture visuelle des cartes, sans lancer l'app Mac

Deux rendus : celui du Mac par les tests (police système), celui de l'iPhone par un argument de débogage (polices du site, vraies données de démonstration).

**Files:**
- Create: `HydroBariOS/CardExport.swift`
- Modify: `HydroBariOS/HydroBariOSApp.swift` (`RootView`)

**Interfaces:**
- Consumes: `FeltCardRenderer.image(_:)`, `MilestoneCard`, `MonthlyRecapCard`, `HydrationManager.weekShares()`, `.monthlyRecap(_:)`, `.monthlySummaries`
- Produces: argument Debug `-HBCards export` ; `CardExport.runIfAsked(manager:)`, absent de Release

- [ ] **Step 1: Écrire l'export**

`HydroBariOS/CardExport.swift` :

```swift
//
//  CardExport.swift
//  HydroBariOS
//
//  Debug : `-HBCards export` écrit chaque carte de partage en PNG dans
//  Documents/cards, avec les polices de l'iPhone, pour la relecture à l'œil
//  (docs/TESTFLIGHT_IOS.md § 19). Absent de Release.
//

#if DEBUG
import SwiftUI
import UIKit

@MainActor
enum CardExport {
    static func runIfAsked(manager: HydrationManager) {
        guard UserDefaults.standard.string(forKey: "HBCards") == "export",
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let folder = documents.appendingPathComponent("cards", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        func write(_ card: some View, _ name: String) {
            guard let image = FeltCardRenderer.image(card), let data = UIImage(cgImage: image).pngData() else { return }
            try? data.write(to: folder.appendingPathComponent("\(name).png"))
        }
        for milestone in Milestone.allCases {
            write(MilestoneCard(milestone: milestone, shares: manager.weekShares()), "milestone-\(milestone.numeralAsset)")
        }
        write(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
        if let month = manager.monthlySummaries.last {
            write(MonthlyRecapCard(recap: manager.monthlyRecap(month)), "month")
        }
        print("[cards] \(folder.path)")
    }
}
#endif
```

`HydroBariOS/HydroBariOSApp.swift` :

```diff
@@ var body: some View @@
                 }
             }
             .task { await SanteRefresh.run() }
+            #if DEBUG
+            .task { CardExport.runIfAsked(manager: manager) }
+            #endif
             // Hors premier plan, plus aucune vibration tenue (spec Sensations § 4).
             .onChange(of: scenePhase) { _, phase in
                 if phase != .active { HapticsService.shared.stopContinuous() }
```

- [ ] **Step 2: Rendre les deux séries**

```bash
vert
rm -rf build/cards-mac build/cards-ios
TEST_RUNNER_HB_CARDS_DIR="$PWD/build/cards-mac" suite ShareCardTests
SIM="HydroBar Shots"; APP=build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl boot "$SIM" 2>/dev/null; xcrun simctl bootstatus "$SIM" -b >/dev/null; xcrun simctl install "$SIM" "$APP"
for l in fr de ja; do
  xcrun simctl launch --terminate-running-process "$SIM" com.adxcool.HydroBar -hasCompletedOnboarding YES -HBSync off -HBDrinks demo -HBCards export -AppleLanguages "($l)"
  sleep 8
  mkdir -p "build/cards-ios/$l"
  cp "$(xcrun simctl get_app_container "$SIM" com.adxcool.HydroBar data)"/Documents/cards/*.png "build/cards-ios/$l/"
done
sips -g pixelWidth -g pixelHeight -g hasAlpha build/cards-ios/fr/*.png | grep -E "pixel|hasAlpha" | sort | uniq -c
```

Expected: VERT ; dix PNG dans `build/cards-mac` ; sept par langue dans `build/cards-ios` ; tous 1080 × 1350, `hasAlpha: no`.

- [ ] **Step 3: Regarder chaque image**

Ouvrir chaque PNG en entier et le comparer à la maquette. Refuser la tâche si l'un de ces points manque :

| Point | Cartes |
|---|---|
| Chiffre ou anneau entier, sourire entier | jalons |
| Aucune ligne de raccord de la trame dans le ciel | toutes |
| Sept vagues, coutures visibles, la semaine vide presque plate | jalons |
| Aucune quantité, aucune raison d'usage | jalons |
| Titre, phrase et « HydroBar » non coupés, en français, allemand et japonais | toutes |
| Premier jour sous le bon jour de semaine, aucun jour à venir | bilan |
| Goutte orange à l'objectif, bleue remplie à la part, claire sans prise | bilan |

Une retouche de place se fait dans `MilestoneScene` ou `MonthDrops`, avec leurs tests, jamais dans la vue.

- [ ] **Step 4: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBariOS/CardExport.swift src/HydroBar/HydroBariOS/HydroBariOSApp.swift && git commit -m "Débogage : -HBCards export écrit les cartes de partage en PNG

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 8: Essentiel et Complet, jusque dans le mode Modifier

**Files:**
- Create: `HydroBarCore/TodayLayoutPreset.swift`, `HydroBarUI/TodayLayoutText.swift`
- Modify: `HydroBarCore/TodayLayout.swift`, `HydroBariOS/TodayEditPanel.swift`
- Modify (par script): `HydroBarShared/Localizable.xcstrings`
- Test: `HydroBarTests/TodayLayoutPresetTests.swift`, `HydroBarTests/TodayLayoutTextTests.swift` (nouveaux)

**Interfaces:**
- Consumes: `TodayLayout` (`key`, `standard`, `decode(_:)`, `encoded()`, `isVisible(_:)`, `setting(_:visible:)`, `moving(_:by:)`, `visibleOrder`), `TodayBlock`
- Produces: `TodayLayout.essential` ; `TodayPreset` = `essential | complete` avec `layout` ; `TodayLayout.preset: TodayPreset?` ; `TodayLayout.onboardingDraft(stored: String?) -> TodayLayout` ; `TodayLayout.reveal(_ block: TodayBlock, in: UserDefaults)`
- Produces: `TodayLayoutText.title`, `.subtitle`, `.reminder`, `.name(_:)`, `.summary(_:showsStreak:)`

- [ ] **Step 1: Écrire les tests**

`HydroBarTests/TodayLayoutPresetTests.swift` :

```swift
//
//  TodayLayoutPresetTests.swift
//  HydroBarTests
//
//  Essentiel et Complet (spec Cartes en feutrine § 2) : valeur vide, aller et
//  retour, combinaison libre, ce que montre l'accueil, et le bloc qu'un geste
//  remontre, jamais une valeur reçue par iCloud.
//

import Foundation
import Testing
@testable import HydroBar

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.layout.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Suite struct TodayLayoutPresetTests {
    @Test func anEmptyValueStillMeansComplete() {
        #expect(TodayLayout.decode("").preset == .complete)
        #expect(TodayLayout.decode(nil).preset == .complete)
        #expect(TodayPreset.complete.layout.encoded().isEmpty)
    }

    @Test func essentialIsWrittenOutAndReadBack() {
        let raw = TodayPreset.essential.layout.encoded()
        #expect(raw == #"{"hidden":["bonus","challenge","drinks","log"],"order":["drinks","streak","challenge","bonus","log"]}"#)
        #expect(TodayLayout.decode(raw) == .essential)
        #expect(TodayLayout.decode(raw).preset == .essential)
        #expect(TodayLayout.essential.isVisible(.streak))
        #expect(TodayLayout.essential.isVisible(.holdButton))
        #expect(TodayLayout.essential.visibleOrder == [.streak])
    }

    @Test func aFreeCombinationIsNoPreset() {
        #expect(TodayLayout.essential.setting(.challenge, visible: true).preset == nil)
        #expect(TodayLayout.standard.setting(.holdButton, visible: false).preset == nil)
        #expect(TodayLayout.standard.moving(.log, by: -1).preset == nil)
        // Revenir au même point recoche le choix.
        #expect(TodayLayout.essential.setting(.log, visible: true).setting(.log, visible: false).preset == .essential)
    }

    @Test func onboardingStartsWithEssentialUnlessALayoutIsStored() {
        #expect(TodayLayout.onboardingDraft(stored: nil) == .essential)
        #expect(TodayLayout.onboardingDraft(stored: "") == .standard)
        let custom = TodayLayout.standard.setting(.bonus, visible: false)
        #expect(TodayLayout.onboardingDraft(stored: custom.encoded()) == custom)
    }

    @Test func aGestureShowsItsBlockAgain() {
        let defaults = freshDefaults()
        defaults.set(TodayLayout.essential.encoded(), forKey: TodayLayout.key)

        TodayLayout.reveal(.challenge, in: defaults)
        var layout = TodayLayout.decode(defaults.string(forKey: TodayLayout.key))
        #expect(layout.isVisible(.challenge))
        #expect(layout.hidden == [.drinks, .bonus, .log])

        TodayLayout.reveal(.bonus, in: defaults)
        layout = TodayLayout.decode(defaults.string(forKey: TodayLayout.key))
        #expect(layout.hidden == [.drinks, .log])

        // Masquer ensuite reste possible.
        defaults.set(layout.setting(.challenge, visible: false).encoded(), forKey: TodayLayout.key)
        #expect(!TodayLayout.decode(defaults.string(forKey: TodayLayout.key)).isVisible(.challenge))
    }

    @Test func revealingAVisibleBlockWritesNothing() {
        let defaults = freshDefaults()
        TodayLayout.reveal(.challenge, in: defaults)
        #expect(defaults.object(forKey: TodayLayout.key) == nil)
    }
}
```

`HydroBarTests/TodayLayoutTextTests.swift` :

```swift
//
//  TodayLayoutTextTests.swift
//  HydroBarTests
//
//  Les textes d'Essentiel et de Complet, dans les neuf langues.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct TodayLayoutTextTests {
    static let keys = [
        "Your Today screen", "Start simple. You can add everything later.",
        "Change your mind anytime with “%@”, at the bottom of the screen.",
        "Essential", "Complete", "Your ring, your streak and your keys.", "Your ring and your keys.",
        "With the challenge, the tips and the log.", "Layout",
    ]

    @Test(.enabled(if: SourceCatalog.isReadable))
    func stringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                let value = SourceCatalog.value(strings, key: key, language: language) ?? ""
                #expect(!value.isEmpty, "\(key) [\(language)]")
                #expect(value.contains("%@") == key.contains("%@"), "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
        #expect(strings["Restore Default Layout"] == nil)
    }

    @Test func aHiddenStreakIsNotMentioned() {
        #expect(TodayLayoutText.summary(.essential, showsStreak: true) != TodayLayoutText.summary(.essential, showsStreak: false))
        #expect(TodayLayoutText.summary(.complete, showsStreak: true) == TodayLayoutText.summary(.complete, showsStreak: false))
    }

    @Test func theReminderQuotesTheRealButton() {
        #expect(TodayLayoutText.reminder.contains(
            String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode")))
    }
}
```

- [ ] **Step 2: Les voir échouer**

Run: `suite TodayLayoutPresetTests`
Expected: `error: type 'TodayLayout' has no member 'essential'`, `error: cannot find 'TodayPreset' in scope`, `TEST FAILED`.

- [ ] **Step 3: Écrire les dispositions**

`HydroBarCore/TodayLayout.swift` :

```diff
@@ struct TodayLayout: Equatable @@
     let order: [TodayBlock]
     let hidden: Set<TodayBlock>
 
+    /// « Complet » : tout, dans l'ordre par défaut. S'écrit `""`.
     static let standard = TodayLayout(order: TodayBlock.movableDefaultOrder, hidden: [])
+    /// « Essentiel » (spec Cartes en feutrine § 2.1) : l'anneau, sa légende,
+    /// la série, la ligne du journal, les touches et le maintien.
+    static let essential = TodayLayout(order: TodayBlock.movableDefaultOrder,
+                                       hidden: [.drinks, .challenge, .bonus, .log])
 
     init(order: [TodayBlock], hidden: Set<TodayBlock>) {
         self.init(rawOrder: order.map(\.rawValue), hidden: hidden)
```

`HydroBarCore/TodayLayoutPreset.swift` :

```swift
//
//  TodayLayoutPreset.swift
//  HydroBarCore
//
//  Les deux dispositions toutes faites d'Aujourd'hui (spec Cartes en
//  feutrine § 2) : Essentiel et Complet, ce que l'accueil propose, et le bloc
//  qu'un geste remontre. La valeur reste locale à l'iPhone. Pur, sauf
//  `reveal`, qui écrit dans les préférences qu'on lui donne.
//

import Foundation

enum TodayPreset: CaseIterable {
    case essential, complete

    var layout: TodayLayout {
        switch self {
        case .essential: .essential
        case .complete: .standard
        }
    }
}

extension TodayLayout {
    /// La disposition toute faite en vigueur ; `nil` pour une combinaison
    /// libre, y compris un simple changement d'ordre.
    var preset: TodayPreset? { TodayPreset.allCases.first { $0.layout == self } }

    /// Ce que l'accueil montre d'abord : Essentiel tant que rien n'est
    /// enregistré sur cet iPhone, sinon la disposition enregistrée. Une valeur
    /// vide mais présente est un choix : Complet.
    static func onboardingDraft(stored: String?) -> TodayLayout {
        stored.map { decode($0) } ?? .essential
    }

    /// Remontre `block` après un geste qui l'active (défi commencé, objectif
    /// adaptatif allumé). N'écrit rien s'il est déjà visible : la valeur vide
    /// reste vide. À n'appeler que depuis un geste sur cet iPhone, jamais
    /// depuis une valeur reçue par iCloud.
    static func reveal(_ block: TodayBlock, in defaults: UserDefaults) {
        let layout = decode(defaults.string(forKey: key))
        guard !layout.isVisible(block) else { return }
        defaults.set(layout.setting(block, visible: true).encoded(), forKey: key)
    }
}
```

- [ ] **Step 4: Écrire les textes**

`HydroBarUI/TodayLayoutText.swift` :

```swift
//
//  TodayLayoutText.swift
//  HydroBar
//
//  Les textes des deux dispositions d'Aujourd'hui, partagés par l'accueil et
//  le mode Modifier (spec Cartes en feutrine § 2.2 et 2.4).
//

import Foundation

enum TodayLayoutText {
    static var title: String {
        String(localized: "Your Today screen", comment: "Onboarding step title: choose what the Today screen shows")
    }

    static var subtitle: String {
        String(localized: "Start simple. You can add everything later.", comment: "Onboarding step subtitle, Today screen")
    }

    /// Le bouton cité garde son nom traduit.
    static var reminder: String {
        String(format: String(localized: "Change your mind anytime with “%@”, at the bottom of the screen.",
                              comment: "Onboarding, Today screen step; %@ is the Edit Today button"),
               String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode"))
    }

    static func name(_ preset: TodayPreset) -> String {
        switch preset {
        case .essential: String(localized: "Essential", comment: "Today layout: only the ring, the streak and the keys")
        case .complete: String(localized: "Complete", comment: "Today layout: every block is shown")
        }
    }

    /// Ce que la disposition montre, sans parler d'une série masquée.
    static func summary(_ preset: TodayPreset, showsStreak: Bool) -> String {
        switch preset {
        case .essential where showsStreak:
            String(localized: "Your ring, your streak and your keys.", comment: "What the Essential layout shows")
        case .essential:
            String(localized: "Your ring and your keys.", comment: "What the Essential layout shows when the streak is hidden")
        case .complete:
            String(localized: "With the challenge, the tips and the log.", comment: "What the Complete layout adds")
        }
    }
}
```

Ajouter les neuf chaînes. Dans la phrase française au bouton cité, l'espace des guillemets est U+202F, écrit `\u202f` dans le JSON.

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'JSON'
[
  {"key": "Essential", "comment": "Today layout: only the ring, the streak and the keys",
   "de": "Wesentlich", "es": "Esencial", "fr": "Essentiel", "it": "Essenziale",
   "ja": "シンプル", "nl": "Eenvoudig", "pt": "Essencial", "zh-Hans": "精简"},
  {"key": "Complete", "comment": "Today layout: every block is shown",
   "de": "Vollständig", "es": "Completa", "fr": "Complet", "it": "Completa",
   "ja": "すべて表示", "nl": "Volledig", "pt": "Completo", "zh-Hans": "完整"},
  {"key": "Your ring, your streak and your keys.", "comment": "What the Essential layout shows",
   "de": "Dein Ring, deine Serie und deine Tasten.", "es": "Tu anillo, tu racha y tus botones.",
   "fr": "L'anneau, votre série et vos touches.", "it": "Il tuo anello, la tua serie e i tuoi tasti.",
   "ja": "リング、連続記録、追加ボタン。", "nl": "Je ring, je reeks en je knoppen.",
   "pt": "O seu anel, a sua sequência e os seus botões.", "zh-Hans": "圆环、连续记录和快捷按钮。"},
  {"key": "Your ring and your keys.", "comment": "What the Essential layout shows when the streak is hidden",
   "de": "Dein Ring und deine Tasten.", "es": "Tu anillo y tus botones.",
   "fr": "L'anneau et vos touches.", "it": "Il tuo anello e i tuoi tasti.",
   "ja": "リングと追加ボタン。", "nl": "Je ring en je knoppen.",
   "pt": "O seu anel e os seus botões.", "zh-Hans": "圆环和快捷按钮。"},
  {"key": "With the challenge, the tips and the log.", "comment": "What the Complete layout adds",
   "de": "Mit der Challenge, den Tipps und dem Protokoll.", "es": "Con el reto, los consejos y el registro.",
   "fr": "Avec le défi, les conseils et le journal.", "it": "Con la sfida, i consigli e il registro.",
   "ja": "チャレンジ、ヒント、記録も表示。", "nl": "Met de uitdaging, de tips en het logboek.",
   "pt": "Com o desafio, as dicas e o registro.", "zh-Hans": "还有挑战、提示和日志。"},
  {"key": "Layout", "comment": "Edit mode of Today: title above the Essential and Complete buttons",
   "de": "Anordnung", "es": "Disposición", "fr": "Disposition", "it": "Disposizione",
   "ja": "配置", "nl": "Indeling", "pt": "Disposição", "zh-Hans": "布局"}
]
JSON
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'JSON'
[
  {"key": "Your Today screen", "comment": "Onboarding step title: choose what the Today screen shows",
   "de": "Dein Bildschirm „Heute“", "es": "Tu pantalla Hoy", "fr": "Votre écran Aujourd'hui",
   "it": "La tua schermata Oggi", "ja": "「今日」の画面", "nl": "Je scherm Vandaag",
   "pt": "A sua tela Hoje", "zh-Hans": "你的“今天”屏幕"},
  {"key": "Start simple. You can add everything later.", "comment": "Onboarding step subtitle, Today screen",
   "de": "Fang einfach an. Du kannst später alles hinzufügen.", "es": "Empieza por lo sencillo. Podrás añadirlo todo más tarde.",
   "fr": "Commencez simple. Vous pourrez tout ajouter plus tard.", "it": "Inizia in modo semplice. Potrai aggiungere tutto più tardi.",
   "ja": "まずはシンプルに。あとからすべて追加できます。", "nl": "Begin eenvoudig. Je kunt later alles toevoegen.",
   "pt": "Comece pelo simples. Você pode adicionar tudo depois.", "zh-Hans": "从简单开始，之后可以添加全部内容。"},
  {"key": "Change your mind anytime with “%@”, at the bottom of the screen.",
   "comment": "Onboarding, Today screen step; %@ is the Edit Today button",
   "de": "Du kannst es jederzeit mit „%@“ unten auf dem Bildschirm ändern.",
   "es": "Puedes cambiar de idea cuando quieras con «%@», al final de la pantalla.",
   "fr": "Vous pourrez changer d'avis avec «\u202f%@\u202f», en bas de l'écran.",
   "it": "Puoi cambiare idea quando vuoi con «%@», in fondo allo schermo.",
   "ja": "画面の下にある「%@」でいつでも変更できます。",
   "nl": "Je kunt het altijd wijzigen met ‘%@’, onder aan het scherm.",
   "pt": "Você pode mudar de ideia quando quiser com “%@”, no fim da tela.",
   "zh-Hans": "随时可以用屏幕底部的“%@”更改。"}
]
JSON
```

Expected: `✓ 6 clé(s)…` puis `✓ 3 clé(s)…`.

- [ ] **Step 5: Remplacer « Rétablir la disposition par défaut »**

`HydroBariOS/TodayEditPanel.swift` :

```diff
@@
 //
 //  Le mode Modifier de l'écran Aujourd'hui (spec Personnalisation § 4.2) :
 //  à la place des blocs, la liste des blocs (montrer, masquer, monter,
-//  descendre), la boisson de « Maintenir pour ajouter » et « Rétablir la
-//  disposition par défaut ». Réglages locaux à l'iPhone, jamais
-//  synchronisés. On réordonne par flèches, accessibles à VoiceOver sans
-//  geste particulier.
+//  descendre), la boisson de « Maintenir pour ajouter », et les deux
+//  dispositions toutes faites, Essentiel et Complet (spec Cartes en feutrine
+//  § 2.4). Réglages locaux à l'iPhone, jamais synchronisés. On réordonne par
+//  flèches, accessibles à VoiceOver sans geste particulier.
 //
 
 import SwiftUI
@@ var body: some View @@
             keysHint
                 .font(BrandFonts.text(13, relativeTo: .footnote))
                 .foregroundStyle(Brand.labelOnDark2)
-            Button { layoutRaw = "" } label: {
-                Text("Restore Default Layout",
-                     comment: "Edit mode of Today: put the blocks back in their default order, all shown")
-                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
-                    .foregroundStyle(Brand.labelOnDark)
-                    .frame(maxWidth: .infinity, minHeight: 44)
-                    .background(Capsule().fill(Brand.glassControl))
-                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
-                    .contentShape(Capsule())
-            }
-            .buttonStyle(PressableStyle())
-            .disabled(layout.isStandard)
-            .opacity(layout.isStandard ? 0.45 : 1)
+            presetButtons(layout)
         }
         .padding(16)
         .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
     }
 
+    // MARK: - Essentiel et Complet
+
+    /// Celle en vigueur est cochée ; une combinaison libre ne coche rien.
+    private func presetButtons(_ layout: TodayLayout) -> some View {
+        VStack(alignment: .leading, spacing: 8) {
+            heading(Text("Layout", comment: "Edit mode of Today: title above the Essential and Complete buttons"))
+            ViewThatFits(in: .horizontal) {
+                HStack(spacing: 10) { ForEach(TodayPreset.allCases, id: \.self) { presetButton($0, current: layout.preset) } }
+                VStack(spacing: 10) { ForEach(TodayPreset.allCases, id: \.self) { presetButton($0, current: layout.preset) } }
+            }
+        }
+    }
+
+    private func presetButton(_ preset: TodayPreset, current: TodayPreset?) -> some View {
+        let isCurrent = preset == current
+        return Button { save(preset.layout) } label: {
+            HStack(spacing: 6) {
+                if isCurrent { Image(systemName: "checkmark").accessibilityHidden(true) }
+                Text(verbatim: TodayLayoutText.name(preset)).fixedSize()
+            }
+            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
+            .foregroundStyle(Brand.labelOnDark)
+            .padding(.horizontal, 14)
+            .frame(maxWidth: .infinity, minHeight: 44)
+            .background(Capsule().fill(isCurrent ? Brand.waterTint : Brand.glassControl))
+            .overlay(Capsule().strokeBorder(isCurrent ? Brand.waterLight.opacity(0.85) : Brand.glassControlRim, lineWidth: 1))
+            .contentShape(Capsule())
+        }
+        .buttonStyle(PressableStyle())
+        .accessibilityValue(Text(verbatim: TodayLayoutText.summary(preset, showsStreak: manager.showStreak)))
+        .accessibilityAddTraits(isCurrent ? .isSelected : [])
+    }
+
     // MARK: - Blocs
 
     /// Une ligne de bloc. Aux tailles d'accessibilité, le nom prend toute sa
```

Retirer la clé morte :

```bash
grep -rn "Restore Default Layout" src/HydroBar --include='*.swift' | grep -v TodayLayoutTextTests
python3 -I - <<'PY'
import json, re
path = "src/HydroBar/HydroBarShared/Localizable.xcstrings"
with open(path, encoding="utf-8") as f:
    catalog = json.load(f)
del catalog["strings"]["Restore Default Layout"]
text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
PY
git diff --stat -- src/HydroBar/HydroBarShared/Localizable.xcstrings
```

Expected: aucun usage dans le code ; 540 lignes ajoutées et 54 retirées environ. Beaucoup plus voudrait dire que le format d'Xcode n'est pas respecté.

- [ ] **Step 6: GREEN**

Run: `suite TodayLayoutPresetTests`, `suite TodayLayoutTextTests`, `suite LocalizationCatalogTests`, puis `vert`.
Expected: `TEST SUCCEEDED` trois fois, puis VERT. Les tests existants de `TodayLayoutTests.swift` passent sans retouche : une valeur vide vaut toujours tout.

- [ ] **Step 7: Vérifier au simulateur, puis commit**

Installer comme à la Task 6, Step 6, puis lancer avec `-hasCompletedOnboarding YES -HBSync off -HBToday edit`. Faire défiler jusqu'en bas : « Disposition », Essentiel et Complet, celui en vigueur coché ; toucher l'un puis l'autre change la liste des blocs ; déplacer un bloc décoche les deux.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarCore/TodayLayout.swift src/HydroBar/HydroBarCore/TodayLayoutPreset.swift src/HydroBar/HydroBarUI/TodayLayoutText.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarTests/TodayLayoutPresetTests.swift src/HydroBar/HydroBarTests/TodayLayoutTextTests.swift && git commit -m "Aujourd'hui : dispositions Essentiel et Complet, une valeur vide reste Complet

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 9: Un bloc qu'on active réapparaît

**Files:**
- Modify: `HydroBarShared/HydrationManager+Challenges.swift`, `HydroBariOS/AdaptiveGoalSettingsForm.swift`
- Test: `HydroBarTests/TodayLayoutPresetTests.swift`

**Interfaces:**
- Consumes: `TodayLayout.reveal(_:in:)` (Task 8) ; `SettingsSyncStore(defaults:now:)`, `.startObserving()`, `.stopObserving()`, `.applyRemote(_:) -> Bool` ; `SyncedSettings.keys` ; `DeviceOnlyKeys.adaptiveSport`, `.adaptiveHeat`
- Produces: rien de nouveau. `reveal` n'est appelée que par trois gestes : `startChallenge`, l'interrupteur de la suggestion de défi, les interrupteurs Sport et Chaleur.

- [ ] **Step 1: Ajouter les tests**

`HydroBarTests/TodayLayoutPresetTests.swift` :

```diff
@@ @Test func revealingAVisibleBlockWritesNothing() @@
         TodayLayout.reveal(.challenge, in: defaults)
         #expect(defaults.object(forKey: TodayLayout.key) == nil)
     }
+
+    /// Un défi commencé sur le Mac arrive ici sans changer l'écran.
+    @Test @MainActor func aValueReceivedFromICloudChangesNoBlock() {
+        let defaults = freshDefaults()
+        let raw = TodayLayout.essential.encoded()
+        defaults.set(raw, forKey: TodayLayout.key)
+        let settings = SettingsSyncStore(defaults: defaults, now: { Date(timeIntervalSince1970: 1_790_000_000) })
+        settings.startObserving()
+        defer { settings.stopObserving() }
+        #expect(settings.applyRemote(.init(key: ActiveChallenge.key, json: "\"noSoda|2026-12-22\"",
+                                           modifiedAt: Date(timeIntervalSince1970: 1_790_000_000))))
+        #expect(defaults.string(forKey: TodayLayout.key) == raw)
+        // Les interrupteurs de l'objectif adaptatif et la disposition ne se synchronisent pas.
+        #expect(SyncedSettings.keys.isDisjoint(with: [TodayLayout.key, DeviceOnlyKeys.adaptiveSport, DeviceOnlyKeys.adaptiveHeat]))
+    }
+
+    /// Les gestes de l'iPhone passent par `reveal`, la réception jamais.
+    @Test(.enabled(if: SourceCatalog.isReadable))
+    func onlyGesturesReveal() {
+        #expect(SourceCatalog.source("HydroBarShared/HydrationManager+Challenges.swift").contains("TodayLayout.reveal(.challenge"))
+        #expect(SourceCatalog.source("HydroBariOS/AdaptiveGoalSettingsForm.swift").contains("TodayLayout.reveal(.bonus"))
+        for file in ["HydroBarShared/SyncReception.swift", "HydroBarShared/SyncedSettingsStorage.swift",
+                     "HydroBarShared/HydrationManager+Sync.swift"] {
+            #expect(!SourceCatalog.source(file).contains("TodayLayout"), "\(file)")
+        }
+    }
 }
```

- [ ] **Step 2: Les voir échouer**

Run: `suite TodayLayoutPresetTests`
Expected: `✘ onlyGesturesReveal()`, deux échecs. `aValueReceivedFromICloudChangesNoBlock` passe déjà : il protège la règle.

- [ ] **Step 3: Remontrer la pastille du défi**

`HydroBarShared/HydrationManager+Challenges.swift`. L'appel vient après la garde `isJournalAvailable` : un défi refusé ne change pas l'écran.

```diff
@@ func startChallenge(_ id: ChallengeID, now: Date = Date()) @@
         UserDefaults.standard.set(ActiveChallenge(id: id, start: start, calendar: .current).encoded(), forKey: ActiveChallenge.key)
         // Lu par l'astuce Défis de l'iPhone : un abandon n'efface pas ce souvenir.
         TipLedger.noteChallengeStarted()
+        #if os(iOS)
+        // Un défi reçu par iCloud ne passe pas ici : l'écran ne change qu'au geste.
+        TodayLayout.reveal(.challenge, in: .standard)
+        #endif
     }
 
     /// Abandon libre : rien n'est gardé de l'essai.
@@ var showsChallengeSuggestion: Bool @@
         set {
             objectWillChange.send()
             UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.challengeSuggestion)
+            #if os(iOS)
+            // Sans quoi l'interrupteur resterait sans effet, pastille masquée.
+            if newValue { TodayLayout.reveal(.challenge, in: .standard) }
+            #endif
         }
     }
 
```

- [ ] **Step 4: Remontrer les plaques de bonus**

`HydroBariOS/AdaptiveGoalSettingsForm.swift`. Pour Sport, seulement si Santé a donné l'accès : sinon l'interrupteur revient à zéro.

```diff
@@ private func setSport(_ isOn: Bool) @@
         }
         Task {
             sport = await HealthAccess.requestWorkoutAccess()
+            if sport { TodayLayout.reveal(.bonus, in: .standard) }
             WorkoutObserver.shared.updateObservation()
             await GoalBonusCenter.shared.refresh()
         }
@@ private func setSport(_ isOn: Bool) @@
     /// réduite. Le cache du jour est vidé : la météo est relue tout de suite.
     private func setHeat(_ isOn: Bool) {
         heat = isOn
+        if isOn { TodayLayout.reveal(.bonus, in: .standard) }
         UserDefaults.standard.removeObject(forKey: DeviceOnlyKeys.heatCache)
         if isOn { heatService.requestAuthorization() }
         Task { await GoalBonusCenter.shared.refresh() }
```

- [ ] **Step 5: GREEN et commit**

Run: `suite TodayLayoutPresetTests`, puis `vert`.
Expected: `TEST SUCCEEDED`, puis VERT. Au simulateur : Modifier Aujourd'hui › Essentiel, puis commencer un défi (la pastille apparaît) et activer Chaleur (« Plaques de bonus » est de nouveau montré).

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift src/HydroBar/HydroBarTests/TodayLayoutPresetTests.swift && git commit -m "Aujourd'hui : commencer un défi ou activer l'objectif adaptatif remontre son bloc

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 10: Étape « Votre écran Aujourd'hui » de l'accueil iPhone

**Files:**
- Modify (réécrit): `HydroBarCore/OnboardingStep.swift`
- Create: `HydroBarUI/OnboardingLayoutStep+iOS.swift`
- Modify: `HydroBarUI/OnboardingView.swift`, `HydroBarUI/OnboardingView+iOS.swift`
- Test: `HydroBarTests/OnboardingAlsoTests.swift`, `HydroBarTests/AlsoPageTests.swift`

**Interfaces:**
- Consumes: `TodayPreset`, `TodayLayout.onboardingDraft(stored:)`, `TodayLayoutText` (Task 8) ; `TodayEditPanel.name(_:)` ; `WaterRingView`, `WaterRingState` ; `UsageReason.hidesStreak` ; `HydrationManager.showStreak`
- Produces: `OnboardingStep` = `reason, goal, presets, layout, reminders, also`, sans `rawValue` ; `phone`, `mac`, `current: [OnboardingStep]` ; `count` ; `at(_ index: Int, in:) -> OnboardingStep` ; `debugIndex(requested:in:) -> Int?`
- Produces: `PhoneOnboardingView.init(…, reason:, layout: Binding<TodayLayout>, stepCount:, …)`, `PhoneOnboardingView.iosLayoutStep`

L'état `step` reste un rang. Il se lit maintenant dans la liste de la plateforme : la quatrième étape est la disposition sur iPhone, les rappels sur Mac.

- [ ] **Step 1: Changer les tests**

`HydroBarTests/AlsoPageTests.swift` : les deux tests d'étapes partent dans l'autre fichier.

```diff
@@ @Suite struct AlsoPageTests @@
         "Undo last drink in ${applicationName}",
     ]
 
-    @Test func onboardingHasFiveStepsEndingWithAlso() {
-        #expect(OnboardingStep.count == 5)
-        #expect(OnboardingStep.allCases.last == .also)
-        #expect(OnboardingStep.reminders.rawValue == 3)
-        #expect(!OnboardingStep.reminders.isLast)
-        #expect(OnboardingStep.also.isLast)
-    }
-
-    @Test func debugStepAcceptsOneToFive() {
-        #expect(OnboardingStep.debugIndex(requested: 1) == 0)
-        #expect(OnboardingStep.debugIndex(requested: 5) == 4)
-        #expect(OnboardingStep.debugIndex(requested: 0) == nil)
-        #expect(OnboardingStep.debugIndex(requested: 6) == nil)
-    }
-
     @Test func appStoreLinkIsTheUniversalListing() {
         #expect(AppLinks.appStore.absoluteString == "https://apps.apple.com/app/id6822246305")
     }
```

`HydroBarTests/OnboardingAlsoTests.swift` :

```diff
@@
 //  OnboardingAlsoTests.swift
 //  HydroBarTests
 //
-//  L'accueil à cinq étapes (spec 2026-12-21 § 2.1) et le code QR du Mac.
+//  Les étapes de l'accueil, six sur iPhone et cinq sur Mac (specs 2026-12-21
+//  § 2.1 et 2026-12-22 § 2.2), et le code QR du Mac.
 //
 
 import Testing
@@
 @testable import HydroBar
 
 @Suite struct OnboardingAlsoTests {
-    /// Les rappels ne sont plus la dernière étape : « Suivant », quelle que soit la raison.
-    @Test func remindersStepSaysNext() {
+    @Test func theLayoutStepIsFourthOnIPhoneAndAbsentOnMac() {
+        #expect(OnboardingStep.phone == [.reason, .goal, .presets, .layout, .reminders, .also])
+        #expect(OnboardingStep.mac == [.reason, .goal, .presets, .reminders, .also])
+        // Les tests tournent sur Mac.
+        #expect(OnboardingStep.current == OnboardingStep.mac)
+        #expect(OnboardingStep.count == 5)
+    }
+
+    @Test func aRankOutsideTheListStaysInBounds() {
+        #expect(OnboardingStep.at(3, in: OnboardingStep.phone) == .layout)
+        #expect(OnboardingStep.at(3, in: OnboardingStep.mac) == .reminders)
+        #expect(OnboardingStep.at(-1, in: OnboardingStep.phone) == .reason)
+        #expect(OnboardingStep.at(9, in: OnboardingStep.mac) == .also)
+    }
+
+    @Test func debugStepFollowsThePlatformList() {
+        #expect(OnboardingStep.debugIndex(requested: 1, in: OnboardingStep.phone) == 0)
+        #expect(OnboardingStep.debugIndex(requested: 6, in: OnboardingStep.phone) == 5)
+        #expect(OnboardingStep.debugIndex(requested: 7, in: OnboardingStep.phone) == nil)
+        #expect(OnboardingStep.debugIndex(requested: 5, in: OnboardingStep.mac) == 4)
+        #expect(OnboardingStep.debugIndex(requested: 6, in: OnboardingStep.mac) == nil)
+        #expect(OnboardingStep.debugIndex(requested: 0, in: OnboardingStep.phone) == nil)
+    }
+
+    /// Seule la raison peut se passer : « Suivant » partout ailleurs.
+    @Test func onlyTheFirstStepCanBeSkipped() {
         let next = String(localized: "Next", comment: "Onboarding navigation")
-        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: nil) == next)
-        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: .habit) == next)
+        for step in 1..<OnboardingStep.phone.count {
+            #expect(OnboardingView.nextTitle(step: step, reason: nil) == next)
+        }
+        #expect(OnboardingView.nextTitle(step: 0, reason: .habit) == next)
+        #expect(OnboardingView.nextTitle(step: 0, reason: nil) != next)
     }
 
     @Test func qrCodeEncodesTheAppStoreLinkAsASquare() throws {
```

- [ ] **Step 2: Les voir échouer**

Run: `suite OnboardingAlsoTests`
Expected: `error: type 'OnboardingStep' has no member 'phone'`, `TEST FAILED`.

- [ ] **Step 3: Deux listes d'étapes**

Remplacer tout `HydroBarCore/OnboardingStep.swift` :

```swift
//
//  OnboardingStep.swift
//  HydroBar
//
//  Les étapes de l'accueil : pourquoi, objectif, touches, écran Aujourd'hui
//  (iPhone seulement, spec Cartes en feutrine § 2.2), rappels, et aussi. Six
//  sur iPhone, cinq sur Mac. L'état `step` d'OnboardingView est un rang dans
//  la liste de la plateforme.
//

import Foundation

enum OnboardingStep: CaseIterable {
    case reason, goal, presets, layout, reminders, also

    static let phone: [OnboardingStep] = allCases
    static let mac: [OnboardingStep] = allCases.filter { $0 != .layout }

    /// Les étapes de cet appareil.
    static var current: [OnboardingStep] {
        #if os(iOS)
        phone
        #else
        mac
        #endif
    }

    static var count: Int { current.count }

    /// L'étape de rang `index`, ramenée dans les bornes.
    static func at(_ index: Int, in steps: [OnboardingStep] = current) -> OnboardingStep {
        steps[min(max(index, 0), steps.count - 1)]
    }

    /// `-HBOnboardingStep N` (à partir de 1) : le rang de l'étape, `nil` hors bornes.
    static func debugIndex(requested: Int, in steps: [OnboardingStep] = current) -> Int? {
        (1...steps.count).contains(requested) ? requested - 1 : nil
    }
}
```

- [ ] **Step 4: Porter la disposition jusqu'à « Terminé »**

`HydroBarUI/OnboardingView.swift` :

```diff
@@
 //  menu avec un objectif de 2 000 ml et des presets arbitraires, sans
 //  explication, et demandait d'emblée l'autorisation des notifications.
 //
-//  Cinq écrans : la raison (« Qu'est-ce qui vous amène ? »), l'objectif
-//  (avec la suggestion de F21, ajustée par la raison), les presets, les
-//  rappels, et « Et aussi » (trois choses à savoir, rien à régler, spec
-//  2026-12-21). C'est au quatrième, et seulement si l'utilisateur active les
-//  rappels, que l'autorisation des notifications est demandée.
+//  La raison (« Qu'est-ce qui vous amène ? »), l'objectif (avec la suggestion
+//  de F21, ajustée par la raison), les presets, l'écran Aujourd'hui (iPhone
+//  seulement, spec 2026-12-22 § 2.2), les rappels, et « Et aussi » (trois
+//  choses à savoir, rien à régler, spec 2026-12-21) : cinq écrans sur Mac, six
+//  sur iPhone (`OnboardingStep`). C'est à l'étape des rappels, et seulement si
+//  l'utilisateur les active, que l'autorisation des notifications est demandée.
 //
 
 import SwiftUI
@@ struct OnboardingView: View @@
     /// La raison choisie à l'étape 1 ; `nil` tant que rien n'est choisi.
     /// Elle n'est enregistrée qu'à « Terminé » (`finishOnboarding`).
     @State private var reason: UsageReason?
+    #if os(iOS)
+    /// La disposition d'Aujourd'hui montrée à l'étape 4 : Essentiel à la
+    /// première installation. Enregistrée elle aussi à « Terminé ».
+    @State private var layout = TodayLayout.onboardingDraft(stored: UserDefaults.standard.string(forKey: TodayLayout.key))
+    #endif
 
     private let stepCount = OnboardingStep.count
 
@@ var body: some View @@
             // l'étape défile alors, le pied et la fenêtre restent fixes.
             ScrollView(.vertical) {
                 Group {
-                    switch OnboardingStep(rawValue: step) ?? .reason {
+                    switch OnboardingStep.at(step) {
                     case .reason: reasonStep
                     case .goal: goalStep
                     case .presets: presetsStep
+                    // Absente de `OnboardingStep.mac` : jamais atteinte ici.
+                    case .layout: EmptyView()
                     case .reminders: remindersStep
                     case .also: alsoStep
                     }
@@ static func nextTitle(step: Int, reason: UsageReason?) -> String @@
             : String(localized: "Next", comment: "Onboarding navigation")
     }
 
-    /// « Done » (ou « Voir les défis ») : la raison est enregistrée et `track`
-    /// masque la série, puis l'hôte ferme l'accueil (et écrit
-    /// hasCompletedOnboarding). Les défis s'ouvrent après, chez l'hôte.
+    /// « Done » (ou « Voir les défis ») : la raison est enregistrée, `track`
+    /// masque la série, l'iPhone garde la disposition d'Aujourd'hui, puis
+    /// l'hôte ferme l'accueil (et écrit hasCompletedOnboarding). Les défis
+    /// s'ouvrent après, chez l'hôte.
     private func finishOnboarding(showingChallenges: Bool = false) {
         manager.completeOnboarding(with: reason)
+        #if os(iOS)
+        UserDefaults.standard.set(layout.encoded(), forKey: TodayLayout.key)
+        #endif
         if showingChallenges { onShowChallenges?() }
         onFinish()
     }
@@ private func updatePreset(at index: Int, displayValue: Double) @@
         manager.setPresetVolume(manager.mlValue(from: displayValue), at: index)
     }
 
-    /// Debug : `-HBOnboardingStep 1…5` ouvre l'accueil à une étape donnée
+    /// Debug : `-HBOnboardingStep 1…6` (5 sur Mac) ouvre l'accueil à une étape donnée
     /// (iPhone et Mac), et `-HBUsageReason forget|habit|active|medical|track`
     /// y présélectionne une raison, pour les captures et la recette.
     private func applyDebugStep() {
@@ var iosBody: some View @@
                             weightText: $weightText,
                             remindersDenied: $remindersDenied,
                             reason: $reason,
+                            layout: $layout,
                             stepCount: stepCount,
                             goalSubtitle: goalSubtitle,
                             presetsSubtitle: presetsSubtitle,
```

`HydroBarUI/OnboardingView+iOS.swift` :

```diff
@@ struct PhoneOnboardingView: View @@
     @Binding var remindersDenied: Bool
     /// La raison de l'étape 1, partagée avec OnboardingView.
     @Binding var reason: UsageReason?
+    /// La disposition d'Aujourd'hui, choisie à l'étape 4 et écrite à « Terminé ».
+    @Binding var layout: TodayLayout
     let stepCount: Int
     let goalSubtitle: String
     let presetsSubtitle: String
@@ struct PhoneOnboardingView: View @@
 
     /// Écrit à la main : avec des états `private`, l'implicite serait privé.
     init(manager: HydrationManager, step: Binding<Int>, weightText: Binding<String>, remindersDenied: Binding<Bool>,
-         reason: Binding<UsageReason?>,
+         reason: Binding<UsageReason?>, layout: Binding<TodayLayout>,
          stepCount: Int, goalSubtitle: String, presetsSubtitle: String,
          remindersSubtitle: String, remindersDeniedLabel: String, suggestedGoal: Double?,
          displayRange: @escaping (ClosedRange<Double>) -> ClosedRange<Double>,
@@ init(manager: HydrationManager, step: Binding<Int>, weightText: Binding<String>, @@
         _weightText = weightText
         _remindersDenied = remindersDenied
         _reason = reason
+        _layout = layout
         self.stepCount = stepCount
         self.goalSubtitle = goalSubtitle
         self.presetsSubtitle = presetsSubtitle
@@ var body: some View @@
                 // celle qui arrive ne se poussent pas.
                 ZStack(alignment: .topLeading) {
                     Group {
-                        switch OnboardingStep(rawValue: step) ?? .reason {
+                        switch OnboardingStep.at(step) {
                         case .reason: iosReasonStep
                         case .goal: iosGoalStep
                         case .presets: iosPresetsStep
+                        case .layout: iosLayoutStep
                         case .reminders: iosRemindersStep
                         case .also: iosAlsoStep
                         }
@@ private var stepTransition: AnyTransition @@
 
     // MARK: Progression
 
-    /// Le petit anneau d'eau, rempli d'un cinquième par étape, et « Step 1 of 5 ».
+    /// Le petit anneau d'eau, rempli d'une part égale par étape, et « Step 1 of 6 ».
     private var progressRow: some View {
         let label = String(format: String(localized: "Step %lld of %lld", comment: "Onboarding progress for VoiceOver"),
                            step + 1, stepCount)
@@ private var presetPreview: some View @@
         .accessibilityHidden(true)
     }
 
-    // MARK: Étape 4 — rappels
+    // MARK: Étape 5 — rappels (l'étape 4 est dans OnboardingLayoutStep+iOS.swift)
 
     private var iosRemindersStep: some View {
         stepLayout(title: String(localized: "Reminders", comment: "Onboarding step title"),
@@ private var iosFooter: some View @@
 
     // MARK: Utilitaires iPhone
 
-    /// Mise en page commune aux cinq étapes : le titre en haut, au même
+    /// Mise en page commune aux six étapes : le titre en haut, au même
     /// endroit d'une étape à l'autre, et le bloc interactif au milieu de la
     /// place qui reste. Quand le contenu dépasse (Dynamic Type, clavier), les
     /// marges tombent à leur minimum et l'étape défile.
```

Run: `grep -rnE "OnboardingStep\(rawValue|OnboardingStep\.[a-z]+\.rawValue|\.isLast" src/HydroBar --include='*.swift'`
Expected: aucune ligne qui parle d'une étape de l'accueil.

- [ ] **Step 5: Écrire l'étape**

`HydroBarUI/OnboardingLayoutStep+iOS.swift` :

```swift
//
//  OnboardingLayoutStep+iOS.swift
//  HydroBar
//
//  L'étape « Votre écran Aujourd'hui » de l'accueil iPhone (spec Cartes en
//  feutrine § 2.2) : Essentiel ou Complet, avec une miniature, puis quatre
//  interrupteurs qui la changent en direct. Rien n'est écrit ici : la
//  disposition choisie s'enregistre à « Terminé » (`OnboardingView`).
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    var iosLayoutStep: some View {
        stepLayout(title: TodayLayoutText.title, subtitle: TodayLayoutText.subtitle) {
            LayoutChooser(layout: $layout, showsStreak: manager.showStreak && reason?.hidesStreak != true)
        }
    }
}

private struct LayoutChooser: View {
    @Binding var layout: TodayLayout
    /// Faux quand la série est masquée, ou le sera par la raison choisie :
    /// ni interrupteur, ni pastille dans les miniatures.
    let showsStreak: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var switches: [TodayBlock] {
        (showsStreak ? [.streak] : []) + [.challenge, .bonus, .log]
    }

    var body: some View {
        // Aux tailles d'accessibilité, les deux choix passent l'un sous l'autre.
        let pair = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        VStack(alignment: .leading, spacing: 14) {
            pair {
                ForEach(TodayPreset.allCases, id: \.self) { choice($0) }
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(switches, id: \.self) { block in
                    if block != switches.first { Rectangle().fill(Brand.hairline).frame(height: 1) }
                    Toggle(isOn: Binding(get: { layout.isVisible(block) },
                                         set: { layout = layout.setting(block, visible: $0) })) {
                        Text(verbatim: TodayEditPanel.name(block))
                    }
                    .tint(Brand.action)
                    .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
                    .frame(minHeight: 48)
                }
            }
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
            Text(verbatim: TodayLayoutText.reminder)
                .font(BrandFonts.text(14, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gatedSensoryFeedback(.selection, trigger: layout)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.35), value: layout)
    }

    /// Le choix en vigueur montre la disposition telle qu'elle est ; l'autre,
    /// ce qu'il donnerait. Une combinaison libre ne coche aucun des deux :
    /// elle se voit dans la miniature d'Essentiel, dont elle part.
    private func choice(_ preset: TodayPreset) -> some View {
        let isSelected = layout.preset == preset
        let shown = preset == .essential && layout.preset == nil ? layout : preset.layout
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button { layout = preset.layout } label: {
            VStack(alignment: .leading, spacing: 10) {
                TodayMiniature(layout: shown, showsStreak: showsStreak)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(verbatim: TodayLayoutText.name(preset))
                            .font(BrandFonts.display(18, weight: .bold, relativeTo: .headline))
                            .foregroundStyle(Brand.labelOnDark)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(isSelected ? Brand.waterLight : Brand.labelOnDark2.opacity(0.6))
                    }
                    Text(verbatim: TodayLayoutText.summary(preset, showsStreak: showsStreak))
                        .font(BrandFonts.text(14, relativeTo: .footnote))
                        .foregroundStyle(Brand.labelOnDark2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(shape.fill(isSelected ? Brand.waterTint : Brand.inset))
            .overlay {
                shape.strokeBorder(isSelected ? Brand.waterLight.opacity(0.85) : Brand.keyRim, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: TodayLayoutText.name(preset)))
        .accessibilityValue(Text(verbatim: TodayLayoutText.summary(preset, showsStreak: showsStreak)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Aujourd'hui en miniature : l'anneau, une barre par bloc visible, les
/// touches et le maintien. L'anneau grandit quand il reste de la place.
/// Décoratif : le choix lit son contenu à VoiceOver.
private struct TodayMiniature: View {
    let layout: TodayLayout
    let showsStreak: Bool

    /// Hauteur et largeur (en part) de chaque bloc ; la ligne du journal reste
    /// toujours, l'aperçu la rend plus haute.
    private var bars: [(id: String, width: CGFloat, height: CGFloat)] {
        layout.order.compactMap { block in
            switch block {
            case .drinks: layout.isVisible(.drinks) ? (block.rawValue, 0.5, 9) : nil
            case .streak: showsStreak && layout.isVisible(.streak) ? (block.rawValue, 0.55, 13) : nil
            case .challenge: layout.isVisible(.challenge) ? (block.rawValue, 0.8, 14) : nil
            case .bonus: layout.isVisible(.bonus) ? (block.rawValue, 1, 18) : nil
            case .log: (block.rawValue, layout.isVisible(.log) ? 1 : 0.4, layout.isVisible(.log) ? 18 : 7)
            case .holdButton: nil
            }
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            WaterRingView(state: WaterRingState(progress: 0.59, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                                isGoalReached: false, bubbles: false),
                          percentText: "", accessibilityLabel: "")
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity, minHeight: 40, maxHeight: .infinity)
            ForEach(bars, id: \.id) { bar in
                GeometryReader { proxy in
                    Capsule().fill(Color.white.opacity(0.12))
                        .frame(width: proxy.size.width * bar.width)
                        .frame(maxWidth: .infinity)
                }
                .frame(height: bar.height)
                .transition(.opacity)
            }
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Brand.waterTintStrong)
                }
            }
            .frame(height: 20)
            if layout.isVisible(.holdButton) {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Brand.action).frame(height: 18)
            }
        }
        .padding(10)
        .frame(height: 210)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.35)))
        .accessibilityHidden(true)
    }
}
#endif
```

- [ ] **Step 6: GREEN**

Run: `suite OnboardingAlsoTests`, `suite AlsoPageTests`, puis `vert`.
Expected: `TEST SUCCEEDED` deux fois, puis VERT.

- [ ] **Step 7: Vérifier au simulateur**

```bash
SIM="HydroBar Shots"; APP=build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl boot "$SIM" 2>/dev/null; xcrun simctl bootstatus "$SIM" -b >/dev/null
xcrun simctl uninstall "$SIM" com.adxcool.HydroBar; xcrun simctl install "$SIM" "$APP"
for l in fr de ja; do
  xcrun simctl launch --terminate-running-process "$SIM" com.adxcool.HydroBar -HBSync off -HBScreen onboarding -HBOnboardingStep 4 -AppleLanguages "($l)"
  sleep 6; xcrun simctl io "$SIM" screenshot "build/verif/layout-$l.png"
done
xcrun simctl ui "$SIM" content_size accessibility-extra-extra-extra-large
xcrun simctl launch --terminate-running-process "$SIM" com.adxcool.HydroBar -HBSync off -HBScreen onboarding -HBOnboardingStep 4 -AppleLanguages "(fr)"
sleep 6; xcrun simctl io "$SIM" screenshot build/verif/layout-ax5.png
xcrun simctl ui "$SIM" content_size large
```

Expected : « Étape 4 sur 6 » à VoiceOver, Essentiel coché, deux miniatures entières (l'anneau ne touche pas le haut, « Maintenir » ne touche pas le bas), quatre interrupteurs, la ligne « Modifier Aujourd'hui ». À la plus grande taille, les deux choix sont l'un sous l'autre et l'étape défile. À la main : Pastille du défi allumée ne coche plus rien ; « Je veux juste voir ce que je bois » à l'étape 1 retire l'interrupteur Série ; fermer l'app avant « Terminé » n'enregistre rien ; « Terminé » laisse Aujourd'hui en Essentiel.

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarCore/OnboardingStep.swift src/HydroBar/HydroBarUI src/HydroBar/HydroBarTests/OnboardingAlsoTests.swift src/HydroBar/HydroBarTests/AlsoPageTests.swift && git commit -m "Accueil iPhone : choisir son écran Aujourd'hui, Essentiel coché d'avance

Six étapes sur iPhone, toujours cinq sur Mac : les tests d'étapes changent.

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 11: Plaques et astuces attendent derrière la note de sécurité

**Files:**
- Modify: `HydroBarCore/TodayPlates.swift`
- Modify: `HydroBariOS/TodayView.swift`, `TodayView+Pane.swift`, `TodayView+Tips.swift`, `TodayView+Invitations.swift` (commentaire)
- Test: `HydroBarTests/TodayPlatesTests.swift`

**Interfaces:**
- Consumes: `HydrationManager.safetyNote: SafetyNote?`, `TodayView.updateShownPlate(fresh:animated:)`, `TodayTipSlot(isCalm:plateShown:)`
- Produces: `TodayPlates.shown(current:candidates:awaitingFresh:safetyNoteShown:) -> TodayPlate?` (`safetyNoteShown` vaut `false` par défaut), `TodayPlates.holdsTips(shown:safetyNoteShown:) -> Bool`

- [ ] **Step 1: Ajouter les tests**

`HydroBarTests/TodayPlatesTests.swift` :

```diff
@@ @Test func todayPlatesWindowClosesWhenThisReturnsRefreshEnds() @@
     #expect(closes)
     #expect(TodayPlateWindow.cap > TodayPlateWindow.grace)
 }
+
+@Test func todayPlatesWaitBehindASafetyNote() {
+    // « Doucement » ou « Objectif largement dépassé » est à l'écran : ni plaque
+    // nouvelle, ni plaque déjà montrée, même à un retour.
+    #expect(TodayPlates.shown(current: nil, candidates: [.goalBonus], safetyNoteShown: true) == nil)
+    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.presetSuggestion], safetyNoteShown: true) == nil)
+    #expect(TodayPlates.shown(current: nil, candidates: [.goalBonus], awaitingFresh: true, safetyNoteShown: true) == nil)
+    // La note fermée, la plus prioritaire revient.
+    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion, .goalBonus]) == .goalBonus)
+}
+
+@Test func todayTipsWaitBehindAPlateOrASafetyNote() {
+    #expect(TodayPlates.holdsTips(shown: .goalBonus, safetyNoteShown: false))
+    #expect(TodayPlates.holdsTips(shown: nil, safetyNoteShown: true))
+    #expect(!TodayPlates.holdsTips(shown: nil, safetyNoteShown: false))
+}
```

- [ ] **Step 2: Les voir échouer**

Run: `suite 'todayPlatesWaitBehindASafetyNote()'` (ce fichier n'a que des fonctions libres, sans suite).
Expected: `error: extra argument 'safetyNoteShown' in call`, `error: type 'TodayPlates' has no member 'holdsTips'`, `TEST FAILED`.

- [ ] **Step 3: Écrire la règle**

`HydroBarCore/TodayPlates.swift` :

```diff
@@
 //  sous l'anneau § 4). Les autres attendent leur tour sans se perdre :
 //  chacune reste candidate tant que sa source la propose. La plaque
 //  « Annuler » n'en fait pas partie : elle a son propre emplacement
-//  au-dessus des touches et ne dure que quelques secondes. Pur.
+//  au-dessus des touches et ne dure que quelques secondes. La note de
+//  sécurité non plus, mais tant qu'elle est à l'écran, plaques et astuces
+//  attendent (spec Cartes en feutrine § 2.5). Pur.
 //
 //  Après la fusion : le rappel du « pourquoi » (`UsageReasonPrompt`) passe
 //  entre `goalBonus` et `presetSuggestion`, la mention Soutien
 //  (`SupportNudgeCard`) en dernier. Une demande d'autorisation des
-//  notifications, si elle apparaît, irait juste après `goalBonus`. La
-//  `SafetyPlate` de la série se pose au-dessus des touches, hors arbitrage,
-//  comme la plaque « Annuler » (`keepBottomVisible` ne réagit qu'à
-//  `addUndo.event`). Chaque cas ajouté met à jour le test d'ordre.
+//  notifications, si elle apparaît, irait juste après `goalBonus`.
+//  `keepBottomVisible` ne réagit qu'à `addUndo.event`. Chaque cas ajouté met
+//  à jour le test d'ordre.
 //
 
 import Foundation
@@ enum TodayPlates @@
     /// derrière une suggestion ignorée. `awaitingFresh` : la fenêtre qui suit
     /// un retour est ouverte (la proposition de bonus arrive de HealthKit ou
     /// de la météo après coup) ; la priorité s'applique à chaque changement,
-    /// jusqu'à la première interaction ou quelques secondes.
-    static func shown(current: TodayPlate?, candidates: Set<TodayPlate>, awaitingFresh: Bool = false) -> TodayPlate? {
+    /// jusqu'à la première interaction ou quelques secondes. `safetyNoteShown` :
+    /// « Doucement » ou « Objectif largement dépassé » est à l'écran, rien d'autre
+    /// ne se montre ; la priorité reprend quand la note est fermée.
+    static func shown(current: TodayPlate?, candidates: Set<TodayPlate>, awaitingFresh: Bool = false,
+                      safetyNoteShown: Bool = false) -> TodayPlate? {
+        guard !safetyNoteShown else { return nil }
         if !awaitingFresh, let current, candidates.contains(current) { return current }
         return TodayPlate.allCases.first { candidates.contains($0) }
     }
+
+    /// Une plaque ou la note de sécurité est à l'écran : les astuces attendent.
+    static func holdsTips(shown: TodayPlate?, safetyNoteShown: Bool) -> Bool {
+        shown != nil || safetyNoteShown
+    }
 }
 
 /// La fenêtre qui suit un retour sur Aujourd'hui : elle reste ouverte jusqu'à
```

- [ ] **Step 4: L'appliquer à l'écran**

`HydroBariOS/TodayView+Pane.swift` :

```diff
@@ var plateCandidates: Set<TodayPlate> @@
     /// (`animated: false` : les plaques ne glissent pas à chaque lancement).
     func updateShownPlate(fresh: Bool = false, animated: Bool = true) {
         let next = TodayPlates.shown(current: fresh ? nil : shownPlate, candidates: plateCandidates,
-                                     awaitingFresh: awaitingFreshPlate)
+                                     awaitingFresh: awaitingFreshPlate,
+                                     safetyNoteShown: manager.safetyNote != nil)
         guard next != shownPlate else { return }
         withAnimation(reduceMotion || !animated ? nil : Self.plateCurve) { shownPlate = next }
     }
```

`HydroBariOS/TodayView.swift` :

```diff
@@ private var pane: some View @@
         // Le premier calcul (ouverture) ne s'anime pas ; la fenêtre de retour
         // se ferme à la première interaction (une prise) ou en quittant l'écran.
         .onChange(of: plateCandidates, initial: true) { old, new in updateShownPlate(animated: old != new) }
+        // Une note de sécurité à l'écran les fait attendre (spec Cartes en feutrine § 2.5).
+        .onChange(of: manager.safetyNote != nil) { updateShownPlate() }
         .onChange(of: scenePhase) { scenePhaseChanged(scenePhase) }
         .onChange(of: addUndo.event?.id) { closePlateWindow() }
         .onChange(of: bonusCenter.isRefreshing) { bonusRefreshChanged(bonusCenter.isRefreshing) }
```

`HydroBariOS/TodayView+Tips.swift` :

```diff
@@ extension TodayView @@
     /// L'emplacement, dans la vitre. `isCalm` est passé par l'appelant comme
     /// `celebration` l'est à `tipsHost`.
     func tipSlot(isCalm: Bool) -> some View {
-        TodayTipSlot(isCalm: isCalm, plateShown: shownPlate != nil || manager.safetyNote != nil)
+        TodayTipSlot(isCalm: isCalm,
+                     plateShown: TodayPlates.holdsTips(shown: shownPlate, safetyNoteShown: manager.safetyNote != nil))
     }
 
     /// L'hôte, sur tout l'écran : `celebration` (`shownBurstID`) est privé à TodayView.swift.
```

`HydroBariOS/TodayView+Invitations.swift` :

```diff
@@ func streakChip(layout: TodayLayout) -> some View @@
         }
     }
 
-    /// Note de sécurité (série calme) : au-dessus des touches, hors
-    /// arbitrage, comme la plaque « Annuler », qu'elle laisse au plus près du pouce.
+    /// Note de sécurité (série calme) : au-dessus des touches. Elle fait
+    /// attendre plaques ponctuelles et astuces ; la plaque « Annuler » garde
+    /// sa place, au plus près du pouce.
     @ViewBuilder
     var safetyNotePlate: some View {
         if let note = manager.safetyNote {
```

- [ ] **Step 5: GREEN, simulateur, commit**

Run: `vert`
Expected: VERT, les deux tests nouveaux passent.

Au simulateur, lancer avec `-hasCompletedOnboarding YES -usageReasonAsked YES -HBSync off -HBBonus heat -HBSuggestion on` : la plaque de bonus est là. Ajouter plus d'un litre : « Doucement » s'affiche, la plaque part, « Annuler » garde sa place. Fermer la note : la plaque revient.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar/HydroBarCore/TodayPlates.swift src/HydroBar/HydroBariOS src/HydroBar/HydroBarTests/TodayPlatesTests.swift && git commit -m "Aujourd'hui : plaques et astuces attendent quand une note de sécurité est à l'écran

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 12: Recette § 19, arguments de débogage et spec amendée

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md` (nouveau § 19, après le § 18 et avant « Arguments de lancement de débogage » ; § 17, points 7, 10 et 12 ; liste des arguments)
- Modify: `docs/superpowers/specs/2026-12-16-boissons-sous-anneau-design.md` (§ 4)

- [ ] **Step 1: Écrire le § 19**

À insérer juste avant `## Arguments de lancement de débogage` :

```markdown
## 19. Cartes en feutrine et écran « Essentiel » (spec 2026-12-22)

**Cartes**

1. `-HBMilestone days7` (puis `firstRing`, `days30`, `days100`, `days365`) : le fond couvre tout
   l'écran, barre d'état et bas compris ; la carte entre avec un léger rebond et la gerbe ;
   Partager et Fermer dessous. Le chiffre, l'anneau et le sourire de la goutte sont entiers.
2. Les sept vagues suivent les sept derniers jours, le plus ancien en haut : avec `-HBDrinks demo`,
   les vagues n'ont pas toutes la même hauteur ; journal vide, elles sont presque plates.
3. Partager → Enregistrer l'image : l'image de Photos est la carte vue à l'écran, sans quantité
   ni raison d'usage. La phrase de rappel de la raison reste à l'écran, hors de l'image.
4. Réglages › Accessibilité › Mouvement › Réduire les animations : fondu seul, ni rebond ni gerbe.
5. VoiceOver : « Jalon atteint », puis la carte lue d'un bloc (titre et phrase), Partager, Fermer ;
   on ne sort pas de la carte vers ce qu'il y a dessous.
6. Texte au maximum : la carte rétrécit, la phrase et les deux boutons restent visibles.
7. Feuille Série : toucher un médaillon acquis rouvre sa carte, sans gerbe ni vibration ; un
   médaillon grisé ne répond pas. Fermer ramène à la feuille. Rouvrir l'app : la carte ne revient
   pas seule.
8. Un jalon atteint alors qu'une feuille ou le tableau de bord est ouvert : la carte attend le
   retour sur Aujourd'hui.

**Bilan du mois** (iPhone : tableau de bord, `-HBDrinks demo` ; Mac : tableau de bord)

9. Une goutte par jour écoulé, sous son jour de semaine (Réglages › Général › Langue et région ›
   Premier jour de la semaine) : orange à l'objectif, bleue remplie à la part atteinte, claire
   sans prise ; aucun jour à venir.
10. Sous la carte : « Meilleur jour », qui n'est plus dans l'image, puis Partager.
11. Mac : Partager et « Copier l'image » ; coller dans Aperçu (Fichier › Nouveau à partir du
    presse-papiers) : 1 080 × 1 350 pixels, la même carte, en police système arrondie.
12. « Maintenir pour ajouter », puis le tableau de bord : pas d'à-coup, la carte est à jour.

**Écran Aujourd'hui**

13. Première installation (`-HBScreen onboarding`, app effacée avant) : six étapes. La quatrième,
    « Votre écran Aujourd'hui », coche Essentiel ; les interrupteurs changent la miniature en
    direct ; une combinaison libre ne coche rien. Avec la raison « Je veux juste voir ce que je
    bois », l'interrupteur Série n'est pas proposé ; avec les autres, il est là.
14. Quitter l'app avant « Terminé », la rouvrir : rien n'est enregistré. Aller jusqu'à
    « Terminé » : Aujourd'hui montre l'anneau, la série, la ligne du journal, les touches et
    « Maintenir pour ajouter », rien d'autre.
15. Mise à jour d'une app déjà réglée : Aujourd'hui n'a pas changé.
16. En Essentiel, commencer un défi : sa pastille apparaît. Réglages › Objectif adaptatif, activer
    Chaleur ou Sport : le bloc « Plaques de bonus » est de nouveau montré (Modifier Aujourd'hui).
    Le masquer ensuite reste possible. Un défi commencé sur le Mac ne change pas l'écran.
17. Modifier Aujourd'hui : « Disposition » propose Essentiel et Complet, celui en vigueur est
    coché ; déplacer un bloc décoche les deux.
18. Texte au maximum : les deux choix passent l'un sous l'autre, rien n'est coupé. VoiceOver lit
    leur contenu et « sélectionné ».
19. Boire plus d'un litre en une heure avec `-HBBonus heat -HBSuggestion on` : « Doucement »
    s'affiche seul, plaques et astuces disparaissent ; « Annuler » garde sa place. Fermer la note :
    la plaque de bonus revient.
```

- [ ] **Step 2: Mettre à jour le § 17 et les arguments**

L'accueil iPhone a une étape de plus : trois points du § 17 et deux arguments changent.

```diff
@@ gardent le détail de chaque fonction) : @@
 
 **Page « Et aussi »**
 
-7. iPhone (`-HBScreen onboarding`) : 5 étapes ; l'étape des rappels dit « Étape 4 sur 5 » et
-   « Suivant » ; la page « Et aussi » porte « Terminé ». `-HBOnboardingStep 5` ouvre directement
+7. iPhone (`-HBScreen onboarding`) : 6 étapes ; l'étape des rappels dit « Étape 5 sur 6 » et
+   « Suivant » ; la page « Et aussi » porte « Terminé ». `-HBOnboardingStep 6` ouvre directement
    la page. Aucun réglage n'est écrit par la page (Retour puis Terminé : rien ne change).
 8. Très grand texte (Réglages › Accessibilité › Affichage et taille du texte › Police plus grande,
    au maximum) : les cartes défilent, le pied de page reste en place, rien n'est tronqué.
 9. « Envoyer le lien » ouvre la feuille de partage avec `https://apps.apple.com/app/id6822246305`.
-10. « Voir les défis » (étape 5 de l'accueil, puis l'astuce Défis sur Aujourd'hui) : depuis
+10. « Voir les défis » (dernière étape de l'accueil, puis l'astuce Défis sur Aujourd'hui) : depuis
     l'accueil, l'anneau s'envole, l'accueil se ferme et le choix des défis s'ouvre ; depuis
     l'astuce, Aujourd'hui reste en place et le choix s'ouvre ; aucun défi n'est lancé ;
     « Terminé » ferme la feuille.
 11. Synchro : `-HBSync off` → la carte « L'autre appareil » ne parle plus de synchro ; sans
     compte iCloud (ou `-HBSyncState noaccount`) → « Connectez-vous à iCloud dans Réglages pour
     synchroniser. »
-12. Mac (premier lancement, ou `-HBOnboardingStep 5` sur un build Debug avec l'accueil affiché) :
+12. Mac (5 étapes ; premier lancement, ou `-HBOnboardingStep 5` sur un build Debug avec l'accueil affiché) :
     la page tient dans la fenêtre 440 × 400 (zone défilante), aussi en allemand
     (`-AppleLanguages "(de)"`) ; le code QR, scanné avec l'appareil photo de l'iPhone, ouvre la
     fiche App Store ; « Ouvrir dans l'App Store » l'ouvre aussi. VoiceOver ignore le code QR.
@@ accepte ces arguments de `xcrun simctl launch` : @@
   `all|weekdays|weekend` ou des numéros, 1 = dimanche) ;
 - `-HBDayDetail -N` : ouvre le détail du jour d'il y a N jours ;
 - `-HBTilt <radians>` : fixe l'inclinaison de l'eau, sans gyroscope ;
-- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (1 à 5, 5 = « Et aussi » ; iPhone et Mac) ;
+- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (iPhone : 1 à 6, 4 = « Votre écran
+  Aujourd'hui » ; Mac : 1 à 5 ; la dernière est « Et aussi ») ;
 - `-HBTips show|reset` : `show` affiche les trois astuces d'Aujourd'hui ensemble, hors règles et
   hors fréquence (TipKit remontre alors aussi les astuces fermées) ; `reset` efface la mémoire de
   TipKit au lancement (astuces vues, fermées, fréquence) ;
@@ accepte ces arguments de `xcrun simctl launch` : @@
   dans l'accueil ;
 - `-HBResetUsageReason YES` : efface la raison et `usageReasonAsked` enregistrées au
   lancement, pour rejouer la carte ;
-- `-HBMilestone days30` : affiche directement le médaillon de jalon ;
+- `-HBMilestone firstRing|days7|days30|days100|days365` : affiche directement la carte du jalon ;
+- `-HBCards export` : écrit les cartes de partage en PNG dans `Documents/cards` de l'app (§ 19) ;
 - `-HBLog form|undo|reset` : dans le journal, ouvre le formulaire de boisson oubliée,
   montre la plaque d'annulation ou la confirmation de « Réinitialiser ma journée » ;
 - `-HBToday undo|undolate|edit|editkey` : sur Aujourd'hui, `undo` montre la plaque « Annuler »
```

- [ ] **Step 3: Amender la spec Boissons sous l'anneau**

```diff
@@ La ligne devient le bloc **« Boissons du jour »** (`TodayBlock.drinks`) de `To @@
 4. *(note de fusion)* Le rappel du « pourquoi » : une seule fois, sans échéance.
 5. **Touche suggérée.** Elle peut attendre des jours sans rien perdre.
 
+**Note de sécurité** (amendé le 22 décembre 2026, spec Cartes en feutrine § 2.5) : « Doucement » et « Objectif largement dépassé » restent dans leur emplacement au-dessus des touches, mais tant que l'une d'elles est à l'écran, plaques ponctuelles et astuces attendent. Elles reviennent, par priorité, quand la note est fermée. « Annuler » n'est pas concernée.
+
 **Stabilité.** Une plaque à l'écran ne cède jamais sa place à une plus prioritaire tant qu'elle attend encore : rien ne saute sous le doigt. La priorité est réappliquée au retour sur l'écran (app au premier plan, feuille refermée, retour du tableau de bord). Ainsi la plaque de bonus ne reste jamais bloquée derrière une suggestion ignorée.
 
 **Bloc masqué.** Si le bloc « Plaques de bonus » est masqué, la proposition de bonus n'est pas candidate. Elle ne retient donc pas la suggestion.
 
 **Places.** Elles ne changent pas : la plaque de bonus à la place de son bloc, la suggestion en fin de vitre, au-dessus de « Modifier Aujourd'hui ».
 
-**Logique (Core, pure).** `TodayPlate` (un cas par plaque, l'ordre des cas est la priorité) et `TodayPlates.shown(current:candidates:)` (nouveau, `HydroBarCore/TodayPlates.swift`). `TodayView` calcule les candidates, garde la plaque montrée en état et la met à jour à chaque changement des candidates (la courbe `plateCurve`, rien avec « Réduire les animations »), puis de zéro au retour sur l'écran.
+**Logique (Core, pure).** `TodayPlate` (un cas par plaque, l'ordre des cas est la priorité) et `TodayPlates.shown(current:candidates:awaitingFresh:safetyNoteShown:)` (nouveau, `HydroBarCore/TodayPlates.swift`). `TodayView` calcule les candidates, garde la plaque montrée en état et la met à jour à chaque changement des candidates (la courbe `plateCurve`, rien avec « Réduire les animations »), puis de zéro au retour sur l'écran.
 
 ## 5. Debug
 
```

- [ ] **Step 4: Relire et commiter**

```bash
grep -n '^## 1[789]\|^## Arguments' docs/TESTFLIGHT_IOS.md
grep -nE "[Éé]tape [0-9] sur 5|1 à 5" docs/TESTFLIGHT_IOS.md
```

Expected: § 17, § 18, § 19, puis les arguments ; plus aucun « sur 5 », et « 1 à 5 » seulement pour le Mac. Vérifier que chaque libellé cité existe dans le catalogue français, avec sa casse.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add docs/TESTFLIGHT_IOS.md docs/superpowers/specs/2026-12-16-boissons-sous-anneau-design.md && git commit -m "Recette § 19 : cartes en feutrine et écran Essentiel

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

## Décisions qui appartiennent à Antoine

1. **La goutte de l'icône absente de certains bilans** (Écart 7). Autre choix possible : la garder toujours, plus petite, au risque de serrer la dernière semaine.
2. **Un iPhone qui ne passe pas par l'accueil** (données venues d'iCloud) reste en Complet. Essentiel lui conviendrait peut-être mieux, mais son écran changerait sans qu'il l'ait demandé.
3. **Police des cartes sur Mac** : la police système arrondie, car celles du site ne sont que dans l'app iPhone. Les embarquer dans l'app Mac donnerait des cartes identiques, pour environ 600 Ko.
4. **Captures App Store 1 et 6** : à refaire après ce lot (hors périmètre dans la spec), avec la disposition à montrer.
5. **Si l'icône est redessinée** : remplacer `src/marketing/assets/drop.png`, relancer `render-cards.cjs`, puis reprendre `MilestoneScene.smileBottom` et le contour du test si la silhouette change.

## Couverture de la spec

| Spec | Task |
|---|---|
| 1.1 Matière | 1, 4 |
| 1.2 Jalons, chiffre et sourire visibles | 2, 4 |
| 1.3 Vagues tirées des jours | 2, 4 |
| 1.4 Bilan du mois, iPhone et Mac | 3, 5 |
| 1.5 Fabrication, poids, géométrie testée | 1, 2, 3, 4 |
| 1.6 Félicitations plein écran, carte retrouvée | 6 |
| 2.1 Deux dispositions | 8 |
| 2.2 Étape de l'accueil | 10 (textes : 8) |
| 2.3 Un bloc qu'on active réapparaît | 9 |
| 2.4 Mode Modifier | 8 |
| 2.5 Une seule plaque, note comprise | 11, spec amendée en 12 |
| 3 Textes | 6, 8 |
| 4 Accessibilité | 5, 6, 8, 10 ; recette 12 |
| 5 Tests | 1 à 6, 8 à 11 ; rendu à l'œil 7 ; recette 12 |
