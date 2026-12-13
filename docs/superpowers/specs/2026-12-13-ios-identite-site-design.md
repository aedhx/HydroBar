# HydroBar iPhone : le monde du site (sous-projet 1)

Date : 13 décembre 2026. Branche : `aedhx/ios-site-identity`, partie de `main` à `760e96d` (phase 1 fusionnée).

## 1. Pourquoi

La phase 1 a livré une app iPhone qui fonctionne, mais avec les composants iOS standard. Antoine l'a jugée « ultra basique », loin de l'identité du site (`src/design/DESIGN.md`, `src/website/`). L'iPhone est le prolongement du Mac qui t'accompagne partout : il doit avoir l'univers du site, avec beaucoup de micro-interactions.

Ce document est le premier des sous-projets de l'app iPhone complète. Leur ordre, décidé le 13 décembre :
1. le monde du site sur iPhone (ce document) ;
2. les données : synchro CKSyncEngine et types de boissons ;
3. le tableau de bord ;
4. Santé, objectif adaptatif, programmes et série ;
5. Apple Watch, Live Activity et bouton Action ;
6. la goutte mascotte.

Il n'y a pas de date de sortie et l'app reste gratuite.

## 2. Décisions

- **Direction A, « la fenêtre sur le bureau ».** Le fond d'écran du site est derrière tout. Chaque surface est une vitre sombre avec son liseré (reflet en haut, filet intérieur, ombre douce).
- **Vitre sombre toujours.** Les écrans de l'app sont en sombre quel que soit le réglage du système. Seule la feuille Réglages suit le thème du système, pour la lisibilité des longues listes.
- **L'eau dans l'anneau.** L'arc garde son rôle : il montre la progression. Le trou de l'anneau se remplit d'eau jusqu'au pourcentage du jour, et cette eau penche avec le gyroscope.
- **Tout en natif (SwiftUI, Canvas, CoreMotion).** Rive est écarté pour l'instant. Chaque élément visuel (anneau, célébration) reste une vue autonome qui reçoit un état, pour qu'une version Rive puisse la remplacer plus tard sans toucher au reste.
- **Le Mac ne change pas.** Toute modification d'un fichier compilé pour le Mac passe par `#if os(iOS)`, et la branche Mac reste celle d'avant, à l'octet près.
- **Validation.** Antoine valide le design dans son ensemble et fera la recette à la fin. Il n'y a pas de validation intermédiaire.

## 3. Le langage visuel sur iPhone

Toutes les valeurs viennent de `src/design/DESIGN.md`.

| Jeton | Valeur | Usage |
|---|---|---|
| `water` → `waterLight` | `#0a84ff` → `#64d2ff` | dégradé de l'eau (arc en diagonale, eau de haut en bas) |
| `goal` → `goalLight` | `#30d158` → `#66d4cf` | uniquement quand l'objectif est atteint |
| `action` / `actionPressed` | `#0068d6` / `#005ec2` | toute surface qui porte un texte blanc |
| `waterTint` / `waterTintStrong` | `#0a84ff` à 25 % / 40 % | touches de preset |
| `track` | gris système à 30 % | piste vide de l'anneau |
| `matDark` / `matDeep` / `matGoal` | `rgba(24,26,33,.62)` / `rgba(14,16,22,.72)` / `rgba(14,40,30,.66)` | teintes des vitres |
| `plate` | `rgba(48,50,60,.66)` | plaque de notification (bandeau Annuler) |
| `glassControl` | blanc à 14 % | boutons ronds en verre |
| `labelOnDark` / `labelOnDark2` | `#ffffff` / `#c9d6ee` | texte principal / secondaire sur vitre |
| `recapDeep` → `recapBright` | `#0058c4` → `#0a6cd6` | carte du récap mensuel |

- **Règles reprises du site :**
  - le vert n'apparaît qu'à l'objectif atteint ;
  - le texte blanc ne se pose jamais sur `#0a84ff`, mais sur `action` ;
  - la piste vide reste grise.
- **Polices.** Bricolage Grotesque sert aux titres et aux chiffres ; Instrument Sans sert au texte, aux boutons et aux libellés.
  - On embarque les versions TTF variables, sous licence OFL : les fichiers du dépôt `google/fonts`, accompagnés de leurs licences.
  - Les polices sont enregistrées dans le code avec `CTFontManagerRegisterFontsForURL`, au lancement de l'app et du widget. Aucun `Info.plist` n'est modifié.
  - Elles passent par `Font.custom(_:size:relativeTo:)` pour suivre Dynamic Type.
  - Les chiffres qui changent utilisent des chiffres tabulaires.
  - En japonais et en chinois, les caractères absents retombent sur la police du système.
- **Fond d'écran.** Il est dessiné en natif (`Canvas`) d'après le site : vert `#6aa98f` en haut à gauche, puis `#3f86a6` et `#3060c0`, jusqu'à `#22389e` en bas à droite, avec trois ou quatre vagues douces.
  - Il est vectoriel, donc net à toute taille, et utilisable dans les widgets.
  - L'image du site (2560 × 1600, en paysage) ne convient pas au portrait.
- **Vitre.**
  - Un matériau iOS (`.ultraThinMaterial`) teinté avec `matDark`.
  - Le liseré se compose d'un reflet de 1 pt en haut à 26 % de blanc, d'un filet intérieur de 1 pt à 12 % de blanc, et d'une ombre `0 24 60` à 22 % de noir.
  - Rayons : 30 pt pour l'écran, 18 pt pour une plaque, 14 pt pour un bouton.
  - Variante « objectif » : la teinte `matGoal`.
- **Mouvement.**
  - Les transitions d'interface suivent la courbe du site, `cubic-bezier(.16, 1, .3, 1)` : 0,2 s pour un bouton, 0,45 à 0,9 s pour un contenu, environ 1 s pour un arc.
  - Le rebond (ressort) est réservé aux objets de l'app : l'eau, la pastille ✓, une touche pressée.
  - Avec « Réduire les animations », tout devient instantané et l'eau reste à plat. Les retours haptiques restent.

## 4. Écrans

### 4.1 Aujourd'hui (refonte complète)

- **En haut :** le bouton Statistiques à gauche et le bouton Réglages à droite, ronds, en verre (`glassControl`). Au centre, « Aujourd'hui » en Bricolage et la date du jour en Instrument Sans.
- **La vitre.** Une seule vitre sombre va du haut jusqu'au bas de l'écran. De haut en bas, elle contient :
  - l'**anneau d'eau** (§ 5), large d'environ 75 % de l'écran, avec en dessous la quantité sur l'objectif et l'allure (« dans les temps », « 12 cl de retard ») ;
  - la pastille du type de journée, si les jours de repos sont activés ;
  - la bouteille, si le mode bouteille est activé ;
  - les trois dernières prises en lignes fines, puis « Journal du jour (n) › » ;
  - la bannière de suggestion de presets, si elle s'applique ;
  - en bas, à portée du pouce : les trois presets en touches `waterTint`, puis « Maintenir pour ajouter » en `action`.
- **Défilement.** Le contenu défile si Dynamic Type l'agrandit, et les commandes du bas restent fixes.

### 4.2 Accueil (refonte complète, partie iOS de `OnboardingView`)

- Le fond d'écran occupe tout l'écran et chaque étape tient dans une vitre.
- Les trois points de progression deviennent un petit anneau qui se remplit d'un tiers à chaque étape.
- **Étape Objectif :** le nombre est en Bricolage, géant et modifiable. L'unité se choisit avec un contrôle segmenté dans le style du site : un puits `fill`, et le segment choisi en `action` avec un texte blanc.
- **Étape Presets :** des touches `waterTint`.
- **Fin de l'accueil :** le petit anneau s'agrandit jusqu'à la place de l'anneau de l'écran Aujourd'hui (`matchedGeometryEffect`), puis l'écran Aujourd'hui apparaît.

### 4.3 Journal du jour (feuille)

- Le fond de la feuille est le fond d'écran avec une vitre `matDeep`.
- Chaque prise est une ligne fine : l'heure en chiffres tabulaires et la quantité. Le balayage pour supprimer reste celui d'iOS.
- Le bandeau « Annuler » devient une **plaque de notification** dans le style du site : matériau `plate`, rayon 18, icône de l'app, texte, bouton « Annuler ».
- Le formulaire « Ajouter une boisson plus tôt » passe en verre, avec `.buttonStyle(.borderless)` sur ses boutons, comme le correctif de la phase 1.

### 4.4 Statistiques (feuille, style seulement)

- Fond d'écran ; chaque bloc de `StatisticsView` est posé sur une vitre ; les chiffres clés sont en Bricolage ; le récap mensuel prend le dégradé `recapDeep` → `recapBright`.
- La structure ne change pas : la refonte en tableau de bord est le sous-projet 3.
- Les vues sont partagées avec le Mac : chaque changement passe par `#if os(iOS)`.

### 4.5 Réglages (feuille)

- La liste iOS est gardée et suit le thème du système. La couleur d'accent est `action` et le titre est en Bricolage.

### 4.6 Widgets iPhone, petit et moyen

- Sous `#if os(iOS)` : un fond d'écran en `containerBackground`, une vitre, l'anneau d'eau dans sa version fixe (sans gyroscope ni animation), les chiffres en Bricolage, et des touches de preset `waterTint` interactives.
- Les widgets de l'écran verrouillé et le widget Mac ne changent pas.

### 4.7 Ce qui ne change pas

- Les notifications : leur apparence est imposée par iOS.
- L'icône : la goutte définitive viendra avec le sous-projet 6.
- Le Mac.

## 5. L'anneau d'eau (`WaterRingView`)

C'est une vue purement d'affichage. Elle reçoit un `WaterRingState` :

```swift
struct WaterRingState: Equatable {
    var progress: Double        // total du jour / objectif, peut dépasser 1
    var paceFraction: Double?   // où l'on devrait être à cette heure, 0…1, nil sans allure
    var tiltRadians: Double     // inclinaison de la surface, déjà amortie
    var wavePhase: Double       // phase de l'ondulation, avance avec le temps
    var isGoalReached: Bool
}
```

- **Arc.**
  - La piste est en `track`, sous un arc à bouts ronds en dégradé `water` → `waterLight`.
  - À l'objectif, l'arc passe en dégradé `goal` → `goalLight`.
  - Au-delà de 100 %, un second tour plus foncé (eau à 60 % de luminosité) recouvre le premier depuis le haut.
  - L'arc affiché correspond à `RingFill.arcFractions(progress:)`.
- **Repère d'allure.** Un petit trait clair posé sur l'anneau, à `paceFraction`.
- **Eau.**
  - Le trou de l'anneau est découpé en cercle et l'eau le remplit jusqu'à `RingFill.waterLevel(progress:)`. Ce niveau est une hauteur, de 0 (vide) à 1 (plein), plafonnée à 1.
  - La surface est une onde douce de faible amplitude, déphasée par `wavePhase` et penchée de `tiltRadians` autour du centre.
  - Le dégradé va de `waterLight` en surface à `water` au fond. À l'objectif, l'eau passe en `goalLight` → `goal`.
- **Centre.**
  - Le pourcentage est en Bricolage 760, à environ un cinquième du diamètre, avec chiffres tabulaires et `.contentTransition(.numericText())`.
  - Une ombre légère garde le texte lisible au-dessus de l'eau.
- **Accessibilité.** Un seul élément VoiceOver, dont le libellé est `manager.progressAccessibilitySummary`.

### Le mouvement de l'eau

- **Le gyroscope (`MotionTilt`, iOS seulement).**
  - `CMMotionManager.deviceMotion` à 60 Hz. L'angle cible vient de la gravité : `atan2(gravity.x, -gravity.y)`, borné à ±0,45 rad.
  - Il ne tourne que si l'écran Aujourd'hui est visible, que l'app est active, que le mode économie d'énergie est coupé et que « Réduire les animations » est désactivé. Sinon, la cible est 0.
- **L'amortissement (`SloshPhysics`, dans Core et testé).**
  - C'est un ressort amorti, appelé à chaque image par une `TimelineView(.animation)` : `step(state, target:, dt:) -> state`, avec raideur 40 et amortissement 9.
  - `dt` est borné à 1/30 s, pour éviter qu'une pause ne fasse sauter l'eau.
  - Le ressort atteint la cible sans dérive et s'arrête dès que l'écart et la vitesse passent sous un seuil, ce qui économise la batterie : la `TimelineView` se met en pause quand l'eau est au repos et que la cible ne bouge plus.
- **L'ondulation.** `wavePhase` avance de 1,2 rad/s quand l'eau bouge, plus lentement au repos. Avec « Réduire les animations », elle s'arrête.

## 6. Micro-interactions

1. **Ouverture.** À l'apparition de l'écran Aujourd'hui, l'arc se remplit de 0 au niveau du jour (environ 1 s, courbe du site), l'eau monte en même temps et le repère d'allure glisse à sa place.
2. **Tap sur un preset.**
   - La touche passe en `action` pendant 0,35 s, avec une légère pression (échelle 0,97).
   - Une goutte part de la touche et tombe dans l'anneau (environ 0,5 s), puis fait une petite éclaboussure de trois ou quatre gouttelettes.
   - Le niveau monte avec un ressort et le pourcentage défile.
   - Retour haptique `.impact(weight: .light)`.
3. **Maintenir pour ajouter.**
   - L'eau monte en direct dans l'anneau, car `currentMl` inclut déjà la prise en cours, et de petites bulles montent dans l'eau.
   - Un tic haptique tous les 10 cl, plus marqué tous les 100 cl. Le compteur existe déjà dans `HoldToAdd`.
   - Au lâcher, le niveau se stabilise avec un ressort.
4. **Objectif atteint (une fois par jour).**
   - Les dégradés de l'arc et de l'eau passent au vert, et la vitre passe à la teinte `matGoal` (0,6 s).
   - Une pastille ✓ verte apparaît avec un ressort, et une gerbe de 20 à 30 gouttelettes part de l'anneau (`Canvas` dans une `TimelineView`, environ 1,2 s).
   - Retour haptique `.success`.
   - `DailyCelebration` (Core) décide si l'on célèbre, avec `GoalCelebration.justReached` et la date du jour mémorisée dans `UserDefaults` (clé `lastCelebratedDay`).
   - Une réouverture le même jour après l'objectif montre directement l'état atteint, sans rejouer la gerbe.
5. **Suppression et annulation.** L'eau redescend et le pourcentage défile à l'envers. Une nouvelle ligne de journal glisse depuis le haut.
6. **Boutons.** Une pression à 0,97, le liseré qui s'éclaircit pendant l'appui, et un retour de 0,2 s.
7. **Réduire les animations.** Tout est instantané, il n'y a ni goutte ni gerbe ; l'état final s'affiche directement. Les retours haptiques restent.

## 7. Architecture

### Nouveau dossier partagé `src/HydroBar/HydroBarBrand/`

C'est un groupe synchronisé, membre de **`HydroBariOS` et `HydroBariOSWidgetExtension` uniquement**, jamais du Mac.

- `BrandFonts.swift` : enregistrement des polices et `Font.brandDisplay(_:relativeTo:)` / `Font.brandText(_:relativeTo:)`.
- `BrandPalette.swift` : les jetons du § 3.
- `Wallpaper.swift` : `WallpaperView`.
- `Glass.swift` : `GlassPane` (modificateur avec ses variantes `dark`, `deep`, `goal`, `plate`), `GlassIconButton` et le style de bouton « pression ».
- `WaterRingView.swift` : `WaterRingState` et `WaterRingView`.
- `Fonts/` : les deux TTF variables et leurs licences OFL.

### Core (`HydroBarCore/`, pur et testé)

- `RingFill.swift` :
  - `arcFractions(progress:) -> (first: Double, second: Double)`. Exemples : 0,4 → (0,4 ; 0) ; 1,3 → (1 ; 0,3) ; au-delà de 2 → (1 ; 1).
  - `waterLevel(progress:) -> Double`, borné à [0, 1].
- `SloshPhysics.swift` : `struct SloshState { var angle, velocity: Double }` et `static func step(_:target:dt:) -> SloshState`, avec `isAtRest`.
- `DailyCelebration.swift` : `shouldCelebrate(previousTotalMl:newTotalMl:goalMl:lastCelebratedDay:today:) -> Bool`, qui s'appuie sur `GoalCelebration.justReached`.

### iPhone (`HydroBariOS/`)

- `MotionTilt.swift` : `ObservableObject` qui publie l'angle cible.
- `TodayView.swift` : réécrit selon le § 4.1.
- `PresetKey.swift` et `HoldToAddButton.swift` : restylé ; la logique de maintien ne change pas.
- `DropEffect.swift` et `CelebrationBurst.swift`.
- `NotificationPlate.swift` : le bandeau Annuler.
- `TodayLogSheet.swift`, `StatisticsSheet.swift` et `SettingsSheet.swift` : restylés selon les § 4.3 à 4.5.
- `HydroBariOSApp.swift` : enregistre les polices au lancement, `.preferredColorScheme(.dark)` sur la racine, et la feuille Réglages en thème système.

### Partagé avec le Mac, uniquement sous `#if os(iOS)`

- `HydroBarUI/OnboardingView.swift` (§ 4.2).
- `HydroBarUI/StatisticsView.swift`, `StatsComponents.swift`, `YearAndMonthViews.swift` (§ 4.4).
- `HydroBarWidget/HydroBarWidget.swift` (§ 4.6) : `BrandFonts.register()` dans l'initialiseur du widget iOS.

### Captures pour la recette

Dans les builds Debug seulement, l'argument de lancement `-HBScreen` vaut `today`, `log`, `stats`, `settings` ou `onboarding` et ouvre directement l'écran voulu. Les agents prennent ainsi des captures sans pouvoir toucher l'écran. Le code est sous `#if DEBUG` dans `HydroBariOSApp`.

## 8. Tests et vérifications

- **Tests unitaires (Swift Testing, sur Mac).**
  - `RingFill` : bornes, second tour, valeurs négatives ou NaN.
  - `SloshPhysics` : converge vers la cible, ne dépasse pas les bornes, `dt` borné, repos atteint.
  - `DailyCelebration` : une seule fois par jour, pas de célébration pour un jour passé ni sous l'objectif.
- **Builds.**
  - Les 223 tests existants restent verts.
  - GUARDS (Core pur), BUILD_APPSTORE (le Mac compile et ne change pas), BUILD_IOS, LINT.
- **Captures simulateur** de chaque écran (`-HBScreen`) avec des données de démonstration, en relecture visuelle. Le gyroscope, les retours haptiques et la célébration se vérifient sur l'appareil lors de la recette d'Antoine.
- **Accessibilité.**
  - Contraste AA du texte blanc sur `action` et de `labelOnDark2` sur la vitre.
  - VoiceOver sur l'anneau et sur les boutons à icône seule.
  - Dynamic Type jusqu'à `accessibility3` sur l'écran Aujourd'hui, sans chevauchement grâce au défilement.
- **Textes.** Les chaînes nouvelles sont traduites dans les 9 langues, et le catalogue ne perd aucune chaîne.

## 9. Hors périmètre

- Le tableau de bord (sous-projet 3).
- La mascotte et l'icône (sous-projet 6).
- La synchro et les types de boissons (sous-projet 2).
- La Watch et la Live Activity (sous-projet 5).
- Rive.
- Le Mac.
- Les widgets de l'écran verrouillé.

## 10. Risques

- **Polices variables et graisse.** `Font.custom` avec une police variable n'applique pas toujours `fontWeight`. On vérifie les noms PostScript des instances nommées, par exemple `BricolageGrotesque-ExtraBold`, et on les utilise directement.
- **Performance.** Il y a un `Canvas` animé et la vitre est un matériau. L'animation est mise en pause quand l'eau est au repos, et coupée hors de l'écran Aujourd'hui.
- **Widgets.** Un `Canvas` dans un widget est rendu une fois, ce qui convient. La taille mémoire du widget est limitée, d'où un fond vectoriel et aucune image lourde.
