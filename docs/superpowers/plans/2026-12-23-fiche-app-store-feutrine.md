# Fiche App Store en feutrine : plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** les images et les textes des deux fiches App Store (iPhone et Mac) passent au style « Feutrine » validé, et disent ce que l'app fait aujourd'hui.

**Architecture:** la chaîne actuelle reste : captures du simulateur (`capture-ios.sh`), gabarits HTML, rendu Playwright (`render.cjs`). Seuls les gabarits, les légendes et les textes changent. Un fichier commun porte les ciels, la mer et la typographie des deux gabarits.

**Tech Stack:** HTML et CSS, Node, Playwright, `src/marketing`.

**Spec:** `docs/superpowers/specs/2026-12-22-fiche-app-store-feutrine-design.md`. Maquettes validées : `docs/superpowers/specs/assets/2026-12-22-fiche-feutrine/` (`iphone-1-4.jpg`, `iphone-5-8.jpg`, `mac-1.jpg` à `mac-3.jpg`, et leurs sources HTML).

## Global Constraints

- Branche `aedhx/ios-integration`, pas de push, jamais de `git stash` nu, ne jamais afficher `DEVELOPMENT_TEAM`, ne pas committer `build/`, `.superpowers/`, `src/marketing/node_modules/`.
- La maquette validée fait foi pour l'allure ; la spec fait foi pour l'ordre, les ciels, les cotes et les textes.
- Ciels par rang : `#f79a63`, `#ffcf5c`, `#8fd3b6`, `#f9b9a6`, `#a9dcf0`, `#27306f` (nuit étoilée), `#ffcf5c`, `#f79a63`. Textes : `#14255c` sur ciel clair, `#fbf3e1` sur la nuit.
- Titres Bricolage Grotesque 800, sous-titres Instrument Sans 600, polices du dépôt. Japonais : Hiragino Sans ; chinois : PingFang SC ; graisse forte.
- iPhone 1320 × 2868, 8 images. Mac 2880 × 1800, 7 images. JPEG, noms actuels, plus `2_free.jpg` sur Mac (les suivantes décalées d'un rang).
- Les captures montrent la vraie app (règle 2.3) ; l'écran iPhone 8 et les écrans Mac restent des recréations fidèles. Aucun avis, note ou chiffre d'utilisateurs inventé.
- Le contrôle de débordement de `render.cjs` reste actif ; aucun avertissement accepté dans les 9 langues.
- Simulateur « HydroBar Shots » seulement. Ne jamais lancer l'app Mac.
- Français : vouvoiement, U+202F avant `;` `:` `?` `!` `%`, apostrophe droite.
- `src/website` et `src/raycast-hydrobar` ne changent pas : ils passent à l'orange le jour de la sortie.

### Task 1: Les huit images iPhone

**Files:** Create `src/marketing/felt-store.css` et/ou `felt-store.js` (ciels, mer, titres, goutte, communs aux deux plateformes) ; Modify `template-ios.html`, `render.cjs`, `capture-ios.sh`, `captions.json`, `README.md`.

- [ ] Écran 1 : Aujourd'hui en disposition Essentiel (argument de lancement de la disposition à trouver dans `docs/TESTFLIGHT_IOS.md`). Écrans 2 à 8 : sujets et titres actuels, sous-titres plus courts, dans les 9 langues.
- [ ] Écran 6 : la feuille Série, plus la vraie carte « 7 jours réguliers » rendue par l'app dans la langue (`-HBCards export`).
- [ ] Écran 8 : dessiné ; ses pourcentages concordent entre eux, avec l'objectif et la quantité affichés.
- [ ] Mer continue : la crête sort à droite d'une image à la hauteur où elle entre à gauche de la suivante. Goutte sur 1, 2 et 8, jamais sur l'interface. Petite icône d'en-tête retirée.
- [ ] Un contrôle automatique du raccord de la mer et de la taille des images dans `render.cjs`.
- [ ] Captures de travail hors de la fenêtre horaire avec `--force`, en fr-FR, en-US, de-DE et ja ; planche contact dans `build/verif/fiche/iphone-<langue>.png` à la taille d'une vignette de recherche et en grand. Les JPEG finaux ne sont pas committés ici : Task 4.

### Task 2: Les sept images Mac

**Files:** Modify `template.html`, `popover.css`, `popover.js`, `data.cjs`, `render.cjs`, `captions.json`, `README.md`, `src/fastlane/check_metadata.py` s'il compte les images.

- [ ] Ordre et ciels du § 5 de la spec, avec `2_free` : « Gratuit. Sans abonnement. Sans compte. ». Bureau dans un cadre de feutrine crème cousu de bleu, jamais noir. Goutte sur 1, 2 et 6.
- [ ] Interface recréée comparée au code actuel : popover, page Rappels (ligne « Sur ce Mac », texte de l'interrupteur qui parle d'espacement), tableau de bord (nouvelle carte du mois), défis.
- [ ] Image 7 : un iPhone à côté du Mac, même heure, mêmes quantités.
- [ ] Mêmes contrôles et planches contact que la Task 1, `build/verif/fiche/mac-<langue>.png`.

### Task 3: Les textes des fiches

**Files:** Modify `src/fastlane/metadata/*/{description,promotional_text,subtitle,keywords,release_notes}.txt` ; Create `src/fastlane/metadata_ios/*` (mêmes fichiers) ; Modify `check_metadata.py`, `docs/PUBLICATION_MAC_APP_STORE.md`.

- [ ] Une description par plateforme, 9 langues, limites d'Apple respectées (nom et sous-titre 30, mots-clés 100, promotion 170, description 4 000) et vérifiées par `check_metadata.py` pour les deux dossiers.
- [ ] À dire : boissons et part d'eau, objectif adaptatif, défis, série calme et jours de grâce, rappels qui s'espacent, réglage par appareil, widgets, Siri et Raccourcis, Santé (iPhone), synchronisation par le compte iCloud de la personne, gratuit, sans abonnement ni compte ni pistage, pack Soutien facultatif et cosmétique.
- [ ] À retirer : « Tout reste sur votre Mac ». Quantités dans les rappels : Mac seulement. Ne rien promettre de la V2 ni de la montre. Aucune promesse de santé.
- [ ] Chaque affirmation vérifiée dans le code, avec sa preuve dans le rapport.

### Task 4: Rendu final, le jour où l'interface est figée

- [ ] Après les essais d'Antoine : `capture-ios.sh` entre 11 h 25 et 23 h 30, `render.cjs --ios`, `render.cjs`, `check_metadata.py`, planches contact des 9 langues relues à l'œil, commit des JPEG.
