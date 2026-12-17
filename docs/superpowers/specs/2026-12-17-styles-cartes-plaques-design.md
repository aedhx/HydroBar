# Styles de cartes et refonte des plaques — design

Date : 2026-12-17 · Branche : `aedhx/ios-sensations` · Validé par Antoine
(« OK et redesign les plaques aussi », puis « go ») sur les maquettes
« Quatre styles de cartes » et « Plaques : avant / après ».

## 1. But

1. Un seul langage de surface pour toute l'app (iPhone et popover Mac), à
   trois niveaux, au lieu d'environ 25 fonds dessinés à la main.
2. Quatre styles de cartes au choix, tous gratuits, réglés par appareil.
3. Une plaque unique sous l'anneau, plus courte et plus précise.

Hors périmètre : le widget (fonds système, mode teinté) ; les touches de
presets (des boutons, pas des cartes) ; les couleurs de l'anneau (thèmes du
pack Soutien, branche `aedhx/ios-soutien`, indépendants de ce chantier).

## 2. Niveaux de surface

| Niveau | Forme | Exemples |
|---|---|---|
| `card` | rectangle continu, rayon **26** | carte de l'anneau, sections et cartes du tableau de bord, feuilles Journal et Détail du jour, carte de l'accueil |
| `plate` | rectangle continu, rayon **18** | plaques sous l'anneau, bandeau « Annuler » du journal, ligne des boissons, cartes KPI, carte du défi Mac, cartes de réglages Mac (rayon Mac 12, voir § 4) |
| `pill` | capsule | « Annuler » d'Aujourd'hui, pastille du défi, pastille du type de jour |

Une surface a aussi une **teinte** : `neutral` (vitre `dark`), `deep`, `goal`
(objectif atteint), `raised` (vitre `plate`). Les panneaux clairs posés
*dans* une carte (`Brand.inset` : gourde, mode Modifier, cartes de l'accueil)
restent tels quels : ce ne sont pas des surfaces. Le récap mensuel (dégradé
plein) garde son dégradé et passe au rayon 26.

## 3. Les quatre styles (iPhone)

Réglage `CardStyle` (Core) : `glass` (Vitre, défaut), `liquid` (Liquide),
`solid` (Plein), `outline` (Contour). Clé `cardStyle` dans
`UserDefaults.standard`, **hors** `SyncedSettings.registry` (par appareil).

| Style | Rendu |
|---|---|
| Vitre | Rendu actuel de `glassPane` à l'identique : `.ultraThinMaterial` + teinte (`Brand.matDark/matDeep/matGoal/plate`), filet `Brand.rim`, reflet haut 26 %, ombre noire 22 % rayon 30 y 24 sur `card` seulement (les `plate` et `pill` n'ont plus d'ombre). Niveau `pill` : le rendu actuel des capsules (`Brand.glassControl` + `Brand.glassControlRim`). |
| Liquide | iOS 26 et plus : `glassEffect(.regular.tint(teinte à 25 %), in: forme)`, sans ombre ajoutée. En dessous d'iOS 26, ce style n'est pas proposé et une valeur `liquid` lue se rend en Vitre. |
| Plein | Aplat opaque, sans matériau ni ombre, filet blanc 8 % : `neutral` #151A2C, `deep` #0E1016, `goal` #0E281E, `raised` #232A40 ; `pill` #232A40. |
| Contour | Voile #0A1432 à 10 %, filet blanc 42 % de 1,5 pt ; teinte `goal` : filet `Brand.goal` à 70 %. Pas de matériau ni d'ombre. |

**Style effectif** (pur, testé) : `CardStyle.effective(stored:reduceTransparency:supportsLiquidGlass:)`
- « Réduire la transparence » activé → `solid`, quel que soit le choix ;
- `liquid` sans Liquid Glass → `glass` ;
- valeur absente ou inconnue → `glass`.

Le style effectif est posé une fois à la racine (`\.cardStyle`, clé
d'environnement dans HydroBarUI) et lu par la primitive de surface.

## 4. Mac (popover et réglages)

Même réglage `cardStyle`, mêmes règles d'effectif. `GlassSurface` et les
cartes du popover lisent `\.cardStyle` :

| Style | Rendu Mac |
|---|---|
| Vitre | `GlassSurface` actuel, à l'identique. |
| Liquide | macOS 26 et plus : `glassEffect(.regular, in: forme)` ; sinon non proposé. |
| Plein | `Color(nsColor: .controlBackgroundColor)` opaque + filet `Theme.Glass.separator`, sans ombre. |
| Contour | Pas de fond, filet `Color.primary` à 18 %, 1 pt. |

Sites Mac : `SettingsCard`/`GlassSurface` (rayon `Theme.Radius.card` = 12,
inchangé), carte du défi (`ChallengeCardMac`), KPI Mac (`KPICardView`), carte
de série Mac (`StatisticsView`, son dégradé reste, seul le contour suit). Le
fond du popover lui-même ne change pas.

## 5. Réglage « Apparence »

- **iPhone** : Réglages › nouvelle ligne « Apparence » (icône
  `paintbrush.fill`, dernière ligne de la première section) → une page avec
  une rangée de vignettes : chaque vignette est une mini carte dessinée avec
  le vrai style, posée sur un mini fond d'écran (`WallpaperView`), avec son
  nom dessous ; la sélection porte une coche et un contour `Brand.water`.
  Pied de section : si « Réduire la transparence » est activé, « Réduire la
  transparence est activé : le style Plein s'applique. »
- **Mac** : Réglages › Général › nouvelle carte « Apparence » avec un
  `Picker` (`.radioGroup`) des styles disponibles et le même pied de page.
- Noms : Vitre / Liquide / Plein / Contour (en : Glass / Liquid / Solid /
  Outline), 9 langues.

## 6. La plaque unique (iPhone)

Composant `PlateView` : rond d'icône 34 pt (SF Symbol coloré sur
`Brand.pillFill`), **titre** court (15 pt semibold), **phrase** (13,5 pt,
`Brand.labelOnDark2`), contenu optionnel (marque Météo), **une action**
pleine largeur (fond `Brand.action`, rayon 12, 44 pt de haut), et un **✕**
en haut à droite (glyphe 26 pt, zone de toucher 44 pt, libellé VoiceOver
« Non merci »). Surface : niveau `plate`, teinte `raised`.

- **Glisser vers la gauche** au-delà de 80 pt (ou d'un geste rapide) refuse,
  comme le ✕, avec la tape `HapticPatterns.undo`. En deçà, la plaque revient
  en place. Avec « Réduire les animations », le geste reste, sans rebond.
  VoiceOver : action d'accessibilité « Non merci ».
- **Objectif adaptatif** : titre « Séance de 45 min » ou « Jusqu'à 31 °C »,
  phrase « Ajouter 250 ml à l'objectif d'aujourd'hui ? », action « Ajouter
  250 ml ». La marque Météo garde sa ligne, sous la phrase.
- **Suggestion de touche** (iPhone ; le Mac garde `PresetSuggestionBanner`) :
  titre « 33 cl revient souvent », phrase « En faire une touche à la place
  de 50 cl ? », action « Remplacer 50 cl ». Tant qu'elle est affichée, la
  touche visée porte un contour pointillé `Brand.waterLight` 1,5 pt et un
  fond `Brand.waterLight` à 16 %.
- **« Annuler » d'Aujourd'hui** : capsule de niveau `pill` ; à gauche, le
  disque de la boisson (`DrinkBadge` existant, 32 pt) ; au bas de la
  capsule, un filet de 2 pt `Brand.waterLight` qui se vide linéairement sur
  la durée de la plaque (`UndoPlateTiming`, 5 s ou 10 s avec VoiceOver).
- **Bandeau « Annuler » du journal** (`NotificationPlate`) : passe sur la
  surface `plate` (donc suit le style) ; sa mise en page de notification
  reste, elle imite une vraie notification.

## 7. Debug et recette

- `-HBCardStyle glass|liquid|solid|outline` impose le style stocké au
  lancement (Debug seulement), pour les captures.
- Recette : `docs/TESTFLIGHT_IOS.md` § 15.

## 8. Tests

Swift Testing : `CardStyle.effective` (les trois règles), valeur inconnue,
clé hors registre de synchro ; textes de la plaque d'objectif adaptatif
(titre, phrase, action, séance et chaleur) ; textes de la suggestion de touche.
Le rendu se vérifie en recette.
