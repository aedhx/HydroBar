# Captures App Store (iPhone et Mac) — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** six captures iPhone (1320 × 2868) et six captures Mac (2880 × 1800) à jour, en 9 langues, produites par deux commandes.

**Architecture:** l'iPhone est capturé pour de vrai au simulateur (`capture-ios.sh`, arguments de debug de l'app) puis posé dans un gabarit HTML rendu par la chaîne Playwright existante (`render.cjs --ios`) ; le Mac reste une recréation HTML (`template.html`) mise à jour.

**Tech Stack:** bash + `xcrun simctl`, Node + Playwright 1.56.1 (`src/marketing`), HTML/CSS.

**Spec:** `docs/superpowers/specs/2026-12-17-captures-app-store-design.md` — elle fait foi sur les écrans, textes, formats et noms de fichiers.

## Global Constraints

- Branche `aedhx/ios-sensations` ; `git branch --show-current` avant chaque commit ; jamais de `git stash` nu ; jamais de `cd` vers un autre checkout ; ne pas commiter `.superpowers/`, `build/` ni `src/marketing/node_modules/`. Trailer : `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Rien d'installé hors du dépôt : `npm install` dans `src/marketing` est permis (dossier local) ; Chromium de Playwright est déjà en cache (`~/Library/Caches/ms-playwright`). Pas de `brew`, pas d'install système.
- Ne JAMAIS lancer l'app Mac. Ne jamais afficher de valeur DEVELOPMENT_TEAM.
- Simulateur : utiliser **uniquement** un simulateur dédié nommé « HydroBar Shots » (créé par le script) ; ne jamais éteindre, effacer ni modifier les autres simulateurs (d'autres sessions s'en servent).
- Build simulateur : `xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim CODE_SIGNING_ALLOWED=NO` ; app : `build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app` ; bundle `com.adxcool.HydroBar`.
- Arguments de debug de l'app (Debug seulement) : voir `docs/TESTFLIGHT_IOS.md` § « Arguments de lancement de débogage » (`-HBScreen today|log|stats|settings`, `-HBPage dashboard`, `-HBDrinks demo|year`, `-HBChallenge <id>:<jour>`, `-HBBonus heat`, `-HBWaveEnergy`, `-HBSync off`, `-HBCardStyle`…). Clé d'accueil terminé : `hasCompletedOnboarding`.
- Langues (dossiers fastlane) : en-US, fr-FR, de-DE, es-ES, it, ja, nl-NL, pt-BR, zh-Hans — locales app correspondantes à déduire de `src/marketing/strings.cjs` (`LOCALES`).
- Textes : français en vouvoiement, U+202F avant ; : ? ! %. Aucun avis, note ni chiffre inventé dans les images.
- Les images sont vérifiées à l'œil (lire les PNG/JPG produits) avant chaque commit ; une alerte système, un texte coupé ou un écran vide est un échec.

---

### Task 1: capture iPhone au simulateur

**Files:** Create `src/marketing/capture-ios.sh` (exécutable, commenté en français) ; Modify `.gitignore` si besoin (rien sous `build/` n'est suivi).

- [ ] Le script : crée au besoin le simulateur « HydroBar Shots » (type iPhone 18 Pro Max, dernier runtime iOS disponible ; `xcrun simctl create`), le démarre, attend qu'il soit prêt, fige la barre d'état (`xcrun simctl status_bar <udid> override --time 9:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100`), construit l'app simulateur si absente, l'installe, accorde/neutralise les autorisations (`xcrun simctl privacy <udid> grant notifications|health… com.adxcool.HydroBar` selon ce qui est supporté, sinon arguments `-HB…`), puis pour chaque langue × écran (§ 2 de la spec) lance l'app (`xcrun simctl launch --terminate-running-process <udid> com.adxcool.HydroBar -AppleLanguages "(xx)" -AppleLocale xx_YY -hasCompletedOnboarding YES -HBSync off …`), attend (≈ 4 s, plus pour le tableau de bord), et `xcrun simctl io <udid> screenshot build/shots/ios/<langue>/<écran>.png`.
- [ ] Options : `--only <langue>` ; `--screen <écran>`.
- [ ] Choisir et documenter dans le script, pour chaque écran, les arguments exacts qui donnent un bel état : eau vivante (`-HBWaveEnergy`), un anneau partiel (~70 %), des boissons variées, un défi en cours avec quelques jours validés (`-HBChallenge` : lire `Challenge.swift`/`ChallengeID` pour un id « sans soda » et un jour 4 ou 5), la plaque Chaleur, le tableau de bord sur un an. Si un écran exige un état que les arguments ne donnent pas, ajouter un argument de debug minimal dans l'app (sous `#if DEBUG`, documenté dans TESTFLIGHT_IOS.md) plutôt qu'un contournement fragile ; lancer alors les tests (`xcodebuild test … -scheme HydroBar … CODE_SIGNING_ALLOWED=NO`).
- [ ] Lancer pour fr-FR et en-US ; **regarder chaque PNG** ; corriger jusqu'à ce que les 12 soient propres (pas d'alerte, pas d'accueil, barre d'état 9:41).
- [ ] Commit « Captures : script de capture iPhone au simulateur ».

### Task 2: gabarit iPhone et rendu

**Files:** Create `src/marketing/template-ios.html` ; Modify `src/marketing/render.cjs` (option `--ios`, combinable avec `--only`), `src/marketing/captions.json` (6 clés iPhone × 9 langues, textes de la spec § 2), et au besoin `data.cjs`.

- [ ] Gabarit 1320 × 2868 au rendu final (viewport 660 × 1434 à l'échelle 2, ou équivalent) : fond sombre et halos comme les captures Mac (`template.html`), icône de l'app, titre (gras, grand) et sous-titre en haut, iPhone dessiné en CSS (corps arrondi ~ 12 % de la largeur, liseré clair fin, ombre) contenant la capture PNG de `build/shots/ios/<langue>/<écran>.png`, coins de l'écran arrondis. Polices : celles de `template.html`.
- [ ] Écran 6 `free` : capture `today` dans l'iPhone, et à côté/derrière le popover Mac rendu par la même logique que `template.html` (réutiliser son code de dessin du popover : extraire ce qu'il faut dans un fichier partagé plutôt que dupliquer), dans la même langue.
- [ ] Sortie `src/fastlane/screenshots/<langue>/iphone_<n>_<écran>.jpg` (JPEG 95), dimensions exactes 1320 × 2868 (vérifier avec `sips -g pixelWidth -g pixelHeight`).
- [ ] Rendre fr-FR, en-US, de-DE ; regarder chaque image ; puis les 9 langues (après `capture-ios.sh` complet) ; contrôle de débordement sans avertissement.
- [ ] Commit « Captures : gabarit et rendu iPhone, 9 langues » (inclure les 54 JPEG).

### Task 3: captures Mac à jour

**Files:** Modify `src/marketing/template.html`, `data.cjs`, `captions.json` ; fichiers de `src/fastlane/screenshots/*/` (renommer `5_bottle.jpg` → `5_challenges.jpg` via `git mv` puis régénérer).

- [ ] Popover du jour : rangée des boissons et carte du défi, fidèles au popover réel (lire `src/HydroBar/HydroBar/MainView.swift`, `ChallengeCardMac.swift`, la rangée des boissons côté Mac ; textes via le catalogue comme le reste du gabarit).
- [ ] Écran 5 `challenges` (remplace `bottle`) ; écran 6 `everywhere` réécrit ; sous-titre `stats` vérifié — textes exacts : spec § 4, 9 langues.
- [ ] Régénérer les 9 langues ; regarder fr-FR, en-US, de-DE ; pas d'avertissement de débordement.
- [ ] Commit « Captures : Mac à jour (boissons, défis, iCloud) ».

### Task 4: documentation et contrôles

**Files:** Modify `docs/PUBLICATION_MAC_APP_STORE.md` (§ 4), `src/marketing/README.md`, `src/fastlane/check_metadata.py` (si elle vérifie des captures).

- [ ] Décrire les deux chaînes et l'ordre : `src/marketing/capture-ios.sh` puis `node src/marketing/render.cjs --ios`, et `node src/marketing/render.cjs` pour le Mac ; la table des 12 écrans ; la règle 2.3.
- [ ] `python3 -I src/fastlane/check_metadata.py` passe (l'étendre aux dimensions iPhone si elle contrôle les images).
- [ ] Commit « Captures : documentation des deux chaînes ».
