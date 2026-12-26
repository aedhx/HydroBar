# Sensations : eau vivante, haptique et verre « Cul sec ! » (iPhone)

Date : 2026-12-16 · Branche : `aedhx/ios-sensations` (depuis `aedhx/ios-perso`, c439e0a)

## 1. But

Rendre l'eau de l'anneau plus vivante sous la main et faire de l'haptique une
signature de l'app sur iPhone, avec ce qu'iOS offre en natif (CoreMotion, Core
Haptics, `sensoryFeedback`). Ajouter un clin d'œil caché aux premières apps
de l'App Store où l'on « buvait » en penchant le téléphone : un verre d'eau
plein écran que l'on vide en le penchant.

Décisions d'Antoine (2026-12-16) :

- L'eau réagit à l'inclinaison **et** aux secousses.
- Haptique sur mesure : l'eau dans la main, l'ajout d'une boisson, les moments
  forts, les gestes de l'interface.
- Deux interrupteurs dans les Réglages : « Vibrations » et « Sentir l'eau »,
  activés par défaut.
- Aucun son.
- Verre caché **et** trouvable : appui long sur l'anneau, et ligne
  « Cul sec ! » en bas des Réglages.
- Le verre vidé ne compte que si l'on touche « Ajouter » à la fin.

Hors périmètre : Mac, widget (un widget ne peut pas vibrer), sons, palier de
série (branche gamification non fusionnée, voir § 9).

Le verre est un **clin d'œil**, pas une reprise : notre dessin, notre nom, un
verre d'eau (pas d'alcool), aucune référence au nom ni à l'aspect d'une app
existante.

## 2. Approche

Les motifs haptiques sont des **données** du noyau : `HapticPattern`, une
liste d'événements (instant, durée, force, netteté, transitoire ou continu),
construite par des fonctions pures selon le contexte (volume ajouté, force du
choc). HydroBarCore les teste. L'iPhone les traduit en `CHHapticPattern`.
Écartés : fichiers AHAP (figés, non paramétrables, non testables) et
`sensoryFeedback` seul (pas de continu, pas de motif propre). `sensoryFeedback`
reste utilisé pour les gestes de l'interface (§ 5.5), où le tic système est le
bon choix.

HydroBarCore n'importe toujours que Foundation, Combine, UserNotifications et
os : la physique, les motifs et le modèle du verre y vivent sans CoreHaptics ni
CoreMotion.

## 3. L'eau de l'anneau

### 3.1 Capteur

`MotionTilt` (iPhone) passe de 30 à **60 Hz**, toujours seulement quand l'écran
Aujourd'hui est visible, découvert, l'app active, hors économie d'énergie et
hors « Réduire les animations » (inchangé). Il publie en plus de la cible
d'inclinaison :

- l'**accélération utilisateur** (`userAcceleration`, en g) dans le plan de
  l'écran (x, y), passée à la physique à chaque mesure ;
- la **gravité complète** (x, y, z), pour le verre (§ 6).

Les publications à 60 Hz ne doivent pas reconstruire `TodayView` : les mesures
brutes vont dans un objet lu par la boucle d'animation, pas dans un
`@Published` observé par la vue entière.

### 3.2 Inclinaison plus vive

| Valeur | Avant | Après |
|---|---|---|
| `TiltFilter.wakeThreshold` | 0,018 rad (1°) | **0,007 rad (0,4°)** |
| `TiltFilter.smoothing` | 0,15 | **0,35** |
| `SloshPhysics.damping` | 9 | **4** (amortissement ≈ 0,32 : 2 à 3 rebonds visibles) |
| `SloshPhysics.stiffness` | 40 | 40 |
| `SloshPhysics.maxAngle` | 0,45 rad (26°) | **0,6 rad (34°)** |

`TiltFilter.settleTolerance` (0,004) reste sous le nouveau seuil de réveil. Les
commentaires et les tests qui citent les anciennes valeurs sont mis à jour.

### 3.3 Secousses

- **Impulsion** : la composante x de l'accélération utilisateur, au-delà d'un
  bruit de 0,05 g, ajoute à la vitesse angulaire `-1,2 × ax` rad/s (l'eau part
  à l'opposé du geste).
- **Énergie des vagues** `energy` ∈ [0, 1] : chaque mesure ajoute
  `0,8 × max(0, |a| − 0,05)` (|a| = norme x, y), bornée à 1 ; elle retombe de
  moitié toutes les **1,2 s** (`energy × 0,5^(dt / 1,2)`).
- **Amplitude** des vagues : `amplitude de base × (1 + 1,5 × energy)` (jusqu'à
  2,5 fois). `WaterRingState` gagne `waveAmplitudeScale` (1 par défaut :
  onboarding et Mac inchangés).
- **Vitesse d'ondulation** : `0,4 + 0,8 × agitation + 0,8 × energy` rad/s
  (agitation = vitesse angulaire / 0,3, bornée à 1), bulles : inchangé.
- **Repos** : l'eau est au repos quand le ressort l'est (seuils actuels)
  **et** `energy < 0,01` ; l'animation s'arrête alors comme aujourd'hui.

### 3.4 Chocs contre le bord

Quand un pas de ressort bute sur ±`maxAngle` avec une vitesse d'au moins
**0,6 rad/s**, le pas renvoie un choc de force `min(|v| / 3, 1)`. La physique
renvoie au plus un choc par pas ; la cadence est limitée côté haptique (§ 5.1).

### 3.5 Inchangé

« Réduire les animations » : eau plate, pas de gyroscope, pas de vibration de
l'eau. Économie d'énergie : gyroscope coupé pour l'anneau, Réglages › Apparence
le dit ; il continue pour « Cul sec ! » (décidé le 2026-12-26). Simulateur : pas de capteur ;
`-HBTilt` reste.

## 4. Service haptique (iPhone)

`HapticsService`, un seul par app, sur le fil principal :

- Ne fait rien si `CHHapticEngine.capabilitiesForHardware().supportsHaptics` est
  faux (simulateur, iPad sans moteur).
- Moteur créé à la première demande, `playsHapticsOnly = true`,
  `isAutoShutdownEnabled = true`. `resetHandler` redémarre le moteur et recrée
  les lecteurs continus ; `stoppedHandler` les oublie.
- Arrêt de tout lecteur continu quand la scène quitte `.active`.
- Lit les deux interrupteurs (§ 7) à chaque demande : « Vibrations » coupé, rien
  ne joue ; « Sentir l'eau » coupé, ni texture ni chocs de l'eau.
- Le réglage iOS « Vibrations système » : aucune API publique ne le lit. Le
  comportement de Core Haptics quand il est coupé se vérifie sur appareil
  (§ 10) et se note dans la recette.
- Debug : l'argument `-HBHaptics log` écrit chaque motif joué (nom et
  paramètres) dans la console, y compris au simulateur, avant le test de
  capacité.

## 5. Motifs

Valeurs de départ, à affiner lors de la recette sur appareil (elles vivent en
constantes nommées du noyau). Force et netteté dans [0, 1].

### 5.1 L'eau dans la main (écran Aujourd'hui)

- **Texture** : un lecteur continu (`CHHapticAdvancedPatternPlayer`, boucle)
  dont la force vaut `0,35 × energy` (plafond 0,35) et la netteté
  `0,1 + 0,2 × energy`, mises à jour par paramètres dynamiques au plus 30 fois
  par seconde. Démarre au-dessus de `energy` 0,08, s'arrête sous 0,03
  (hystérésis). Rien quand l'eau est calme.
- **Choc** (§ 3.4) : transitoire de force `0,2 + 0,4 × choc`, netteté 0,25 ;
  au plus un toutes les **120 ms**.
- Seulement quand l'anneau anime l'eau (mêmes conditions que le gyroscope).

### 5.2 Ajout d'une boisson

- **Versement** `pour(volumeMl:)` : un continu de netteté 0,2, de force
  0,25 (≤ 150 ml) à 0,45 (≥ 1 000 ml), de durée 0,4 s (≤ 150 ml) à 1,2 s
  (≥ 1 000 ml), interpolées linéairement ; des « glou » transitoires toutes
  les 0,18 s (force 0,35 à 0,6, netteté 0,35) ; un transitoire final 0,6 / 0,5.
  Joué par les touches rapides, « Maintenir pour ajouter » et le formulaire
  d'ajout du Journal du jour. Pas pour les prises reçues par
  la synchro ni le widget. La durée suit la montée de l'eau à l'écran.
- **Maintien** : pendant « Maintenir pour ajouter », un continu dont la force
  monte de 0,1 à 0,6 avec la quantité en cours ; les tics `.increase` actuels
  restent ; à l'ajout, le versement de la quantité finale. Le
  `sensoryFeedback(.light)` des touches rapides est remplacé par le versement.

### 5.3 Moments forts

| Moment | Motif |
|---|---|
| Objectif atteint (remplace `.success`) | continu montant 0 → 0,7 en 0,5 s, puis transitoires à 0,6 / 0,75 / 0,9 s, force 0,8 / 0,9 / 1, netteté 0,8 |
| Condition du jour d'un défi actif remplie (passage faux → vrai après une prise locale ; défis « fin de journée » exclus) | deux transitoires à 0 et 0,12 s, 0,7 / 0,6 |
| « Annuler » (plaque d'ajout, journal, réinitialisation annulée) | trois transitoires à 0 / 0,07 / 0,14 s, force 0,6 / 0,45 / 0,3, netteté 0,5 → 0,3 |
| « Réinitialiser ma journée » confirmé | transitoire 0,8 / 0,4, puis continu 0,6 s de 0,7 à 0, netteté 0,15 (vidange) |

### 5.4 Le verre (§ 6)

- **Gorgée** : transitoire de force 0,4 à 0,7 (selon le débit), netteté 0,3 ;
  cadence de 0,45 s (débit faible) à 0,18 s (débit maximal).
- **Verre vide** : le motif « objectif atteint » en plus court (montée 0,3 s,
  deux transitoires).
- **Remplir** : `pour(volumeMl: 250)`.
- **Ouverture par appui long** : un transitoire 0,6 / 0,6.

### 5.5 Gestes de l'interface (`sensoryFeedback(.selection)`)

Changement de page (Aujourd'hui ↔ Tableau de bord), changement de période et
de jour dans le tableau de bord, déplacement d'un bloc en mode édition, choix
de la boisson de « Maintenir ». Chaque `sensoryFeedback` passe par la forme à
condition et ne joue pas si « Vibrations » est coupé. Les
`sensoryFeedback` existants (onboarding, `.increase` du maintien) suivent la
même règle.

## 6. Le verre « Cul sec ! »

### 6.1 Accès

- **Appui long** (0,6 s) sur l'anneau d'Aujourd'hui, hors mode édition :
  transitoire d'ouverture, puis le verre en `fullScreenCover`. Le geste ne gêne
  pas le défilement, ni le tap éventuel sur l'anneau.
- **Réglages** : une dernière section, une ligne « Cul sec ! » qui ouvre le
  même écran.
- Debug : `-HBGlass` ouvre le verre au lancement.

### 6.2 Écran

Fond sombre de l'app, un grand verre dessiné en `Canvas` (le nôtre : verre
droit légèrement évasé, reflets discrets), plein d'eau avec des bulles. La
surface suit la physique du § 3 : elle reste à l'horizontale quand on tourne
l'iPhone (angle de l'eau = inclinaison dans le plan de l'écran, jusqu'à 90°
ici) et fait des vagues aux secousses. Le gyroscope tourne tant que l'écran est
ouvert et l'app active.

En haut : ✕ « Fermer ». En bas, selon l'état : l'invite « Penchez l'iPhone pour
boire », ou, verre vide, « Remplir » et la plaque d'ajout (§ 6.4). Le
glissement vers le bas ferme aussi.

### 6.3 Boire

Modèle du noyau `DrinkingGlass` : `level` ∈ [0, 1], plein à l'ouverture.

- **Bascule** = angle entre l'axe long du téléphone et la verticale,
  `acos(−gravity.y)` (0 debout, 90° à plat, toute direction).
- Sous **60°**, rien ne coule. Au-delà, le **débit** vaut
  `min((bascule − 60°) / 30°, 1,5)` et le niveau baisse de
  `0,25 × débit` par seconde (un verre plein se vide en 4 s à 90°).
- Redresser arrête le débit aussitôt. Le niveau ne remonte jamais seul.
- Écran vers le ciel (gravité z < −0,7, téléphone posé sur une table) :
  rien ne coule, quelle que soit la bascule.
- Le verre atteint 0 : état « vide », motif « verre vide », la plaque.

### 6.4 Fin

- Plaque « Ajouter 25 cl à ma journée ? » (volume affiché dans l'unité choisie)
  et bouton « Ajouter ». Rien ne s'ajoute sans ce tap.
- « Ajouter » ajoute 250 ml d'eau (la boisson eau par défaut) par le chemin
  normal (synchro, Santé, célébration), joue le versement et devient
  « 25 cl ajoutés · Annuler » pendant la durée de `UndoPlateTiming`.
- « Remplir » remet le verre plein (animation de montée, versement) ; la plaque
  disparaît. On peut boire et ajouter plusieurs fois.

### 6.5 Accessibilité

- Le verre : « Verre d'eau, rempli à N % ».
- VoiceOver : action « Boire une gorgée » (−25 % du niveau, gorgée haptique) ;
  les boutons gardent leurs libellés.
- « Réduire les animations » : surface plate, pas de vagues ni bulles, mais la
  bascule fait toujours baisser le niveau ; le niveau change sans animation.
- Sans gyroscope : l'invite devient « Touchez le verre pour boire une gorgée »
  et un tap boit une gorgée. Debug : `-HBGlassTilt <degrés>` impose une
  bascule au simulateur.

## 7. Réglages

Nouvelle section « Vibrations » dans les Réglages de l'iPhone, avant la
section « Cul sec ! » :

- « Vibrations » (`hapticsEnabled`, vrai par défaut) : coupe tout, y compris
  les `sensoryFeedback`.
- « Sentir l'eau » (`waterHapticsEnabled`, vrai par défaut), grisé quand
  « Vibrations » est coupé : coupe la texture et les chocs de l'eau (§ 5.1),
  pas les gorgées du verre.

Clés propres à l'appareil (UserDefaults standard), jamais dans
`SyncedSettings` ; un test le vérifie, comme pour `DeviceOnlyKeys`.

## 8. Textes

Neuf langues via `src/scripts/add-strings.py` puis STRINGS_FIX. Français
avec « vous » et U+202F devant ; : ? ! %. Textes : « Vibrations », « Sentir
l'eau », pied de section expliquant les deux, « Cul sec ! », « Penchez
l'iPhone pour boire », « Touchez le verre pour boire une gorgée »,
« Remplir », « Ajouter %@ à ma journée ? », « Ajouter », « %@ ajoutés »,
« Annuler », « Fermer », « Boire une gorgée », « Verre d'eau, rempli à %d % ».
Les traductions gardent le jeu de mots ou un équivalent idiomatique
(« Ex! », « ¡Hasta el fondo! », « Bottoms up! »…).

## 9. Notes de fusion

- **Gamification** (`aedhx/ios-gamification`, série calme) : à la fusion, brancher la double
  tape du § 5.3 sur le passage d'un palier de série, et le contrôle
  « Vibrations » sur ses éventuels `sensoryFeedback`.
- `SloshPhysics` change de valeurs : l'onboarding de la branche
  `aedhx/ios-onboarding-why` utilise `WaterRingView` avec `tiltRadians: 0` et n'est pas
  touché.

## 10. Tests et recette

**Noyau (Swift Testing)** :

- Physique : impulsion de secousse (signe, seuil de bruit), énergie bornée et
  demi-vie, repos exigeant `energy < 0,01`, choc au bord au-delà de 0,6 rad/s
  seulement, nouvelles valeurs du filtre (réveil à 0,4°, tremblement ignoré).
- Motifs : versement plus long et plus fort avec le volume, bornes à 150 et
  1 000 ml ; texture plafonnée à 0,35 ; chaque motif a des instants croissants,
  des forces et nettetés dans [0, 1].
- Verre : rien sous 60°, débit croissant puis plafonné, vidage en 4 s à 90°,
  état vide à 0, remplissage, gorgée −25 %.
- Réglages : clés absentes de la synchro, défauts vrais.

**Simulateur** : `-HBGlass`, `-HBGlassTilt`, `-HBHaptics log` pour voir les
motifs joués ; captures de l'écran du verre et de la section Réglages.

**Appareil** (`docs/TESTFLIGHT_IOS.md` § 10) : sensation de l'eau (texture,
chocs, rien au repos), secousses et rebonds, versement selon le volume,
maintien, objectif, défi, Annuler, Réinitialiser, gestes, interrupteurs, effet
de « Vibrations système » coupé, verre (accès par appui long et Réglages, débit,
plaque, Remplir, VoiceOver), batterie et chaleur après 5 min sur Aujourd'hui.
