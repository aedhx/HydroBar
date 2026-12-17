# Demande d'avis App Store — design

Date : 2026-12-17 · Branche : `aedhx/ios-sensations` · File produit : point 5

## 1. But

Demander une note App Store au moment où l'utilisateur est content : juste
après la fête de l'objectif, jamais pendant un geste. On s'appuie sur la
fenêtre système d'Apple (`requestReview`), qui décide seule de s'afficher
(trois fois par an au plus) : l'app ne fait que choisir le moment.

## 2. Règle d'éligibilité (Core, pure)

`ReviewPrompt.decision(log:now:version:last:calendar:)` répond `.ask` si et
seulement si, dans l'ordre :

1. **Jours d'objectif ≥ 5** : journées du journal dont l'objectif est
   enregistré (`dailyGoals`), strictement positif, et atteint en part
   comptée (`total(on:) ≥ goal`). Une journée sans objectif noté ne compte
   pas.
2. **Ancienneté ≥ 7 jours** : entre le début du jour de la première prise
   du journal et le début du jour courant.
3. **Pas déjà demandé pour cette version** (`CFBundleShortVersionString`).
4. **Écart ≥ 120 jours** depuis la dernière demande.

Sinon, la décision nomme la première règle non remplie (`tooFewGoalDays(n)`,
`tooNew`, `alreadyAskedThisVersion`, `tooSoon`), pour le journal de debug.

La dernière demande (`date`, `version`) est un `ReviewPrompt.Record` encodé en
JSON sous la clé `reviewPromptLast` de `UserDefaults.standard`. Elle reste sur
l'appareil : la clé n'entre pas dans `SyncedSettings.registry`.

## 3. Le moment (iPhone)

- La fête de l'objectif (`shownBurstID` change dans `TodayView`) ouvre une
  attente de 60 secondes.
- Pendant l'attente, dès que l'écran est **calme** depuis 2 secondes, on
  évalue la règle ; si `.ask`, on enregistre la demande puis on appelle
  `requestReview`.
- **Calme** = rien ne couvre Aujourd'hui (`isHidden` faux : ni Réglages, ni
  journal, ni « Cul sec », ni autre page), pas de maintien en cours, pas de
  plaque « Annuler », pas de mode Modifier ni d'éditeur de touche, app au
  premier plan.
- Si l'écran n'est pas calme dans la minute, l'attente tombe : rien jusqu'à
  la prochaine fête (au plus une par jour).
- Un objectif atteint par une prise venue du Mac ou du widget ne joue pas de
  fête sur l'iPhone, donc ne demande rien.

Le déclencheur est un modificateur à part (`ReviewPromptTrigger`) : `TodayView`
ne lui passe que la fête et l'état calme.

## 4. Hors périmètre

- **Mac** : pas de demande. L'app vit dans la barre des menus ; la fenêtre
  d'Apple s'ouvrirait hors du popover (règle « pas de fenêtres Mac
  séparées »). À revoir après publication.
- **Bouton « Noter HydroBar »** dans les Réglages : il faut l'identifiant App
  Store, qui n'existe qu'à la publication. À faire avec les captures App Store.

## 5. Debug et recette

- `-HBReview force` : ignore la règle (le moment calme reste exigé) et
  n'enregistre pas la demande, pour rejouer. Sur un build de développement,
  Apple affiche toujours sa fenêtre sans rien publier ; sur TestFlight, jamais.
- `-HBReview log` : écrit la décision dans la console (`[review] …`).
- Recette : `docs/TESTFLIGHT_IOS.md` § 14.

## 6. Tests

Règle seule (Swift Testing, `ReviewPromptTests`) : seuil de 5 jours, jour
sans objectif ignoré, objectif nul ignoré, ancienneté, même version, écart de
120 jours, première demande, enregistrement (`Record` aller-retour JSON).
