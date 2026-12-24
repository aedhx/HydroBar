# Thème Feutrine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development.

**Goal:** Un thème « Feutrine » (jour et nuit) au choix avec le Verre, sur iPhone et dans le popover du Mac.

**Architecture:** `AppTheme` pur dans Core, propre à l'appareil. Le style effectif passe par `\.cardStyle` (nouveau cas `.felt`, jamais proposé dans « Style des cartes »). Les jetons `Brand.*` restent des `Color` statiques mais se résolvent selon le thème et l'apparence. La matière est faite d'images préparées une fois (tuile, bords en neuf morceaux, boudin), teintées à l'affichage.

**Tech Stack:** Swift/SwiftUI, iOS 18, macOS 15.1, Swift Testing, Playwright pour préparer les images.

**Spec:** docs/superpowers/specs/2026-12-24-theme-feutrine-design.md (fait foi pour les couleurs et le périmètre)

## Global Constraints

- Verre inchangé au pixel près. Widgets, montre, Réglages, cartes à partager inchangés.
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. HydroBarBrand est compilé par le widget sans Core complet ni UI : vérifier que le widget compile.
- Dossiers synchronisés : ne jamais modifier le pbxproj. Fichier ≤ 600 lignes, type ≤ 400, ligne ≤ 160.
- Chaînes : `src/scripts/add-strings.py`, 9 langues, vouvoiement en français, U+202F avant ; : ? ! %, apostrophe droite.
- Clé de stockage : `appTheme` (`glass` | `felt`), `UserDefaults.standard`, jamais synchronisée. Debug : `-HBTheme felt|glass`.
- Jamais lancer l'app Mac Debug ni l'app installée : elle partage les vraies données. Rendus Mac par `ImageRenderer`/`NSHostingView` dans les tests seulement.
- Simulateur : seulement « HydroBar Shots » (D2051930-9294-4937-9AC0-B0D2280F6423). Jamais `-allowProvisioningUpdates`. Jamais `git stash`, jamais de push.
- `. build/theme.sh` puis `suite X` en itérant, `vert` avant chaque commit (TEST/IOS/GARDES/LINT à 0).
- Avant chaque commit, `git branch --show-current` = `aedhx/theme`. Commits en français, fin : `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.

---

### Task 1: Le thème et ses couleurs (iPhone, sans matière)

**Files:** Create `HydroBarCore/AppTheme.swift`, `HydroBarBrand/FeltPalette.swift`, `HydroBarTests/AppThemeTests.swift`, `HydroBarTests/FeltPaletteTests.swift`. Modify `HydroBarCore/CardStyle.swift`, `HydroBarUI/CardStyleEnvironment.swift`, `HydroBarUI/CardStyleText.swift`, `HydroBarBrand/BrandPalette.swift`, `HydroBariOS/CardSurface.swift`, `HydroBarUI/GlassSurface.swift`, et chaque `preferredColorScheme(.dark)` / `environment(\.colorScheme, .dark)` de l'app iPhone.

**Produces:**
- `enum AppTheme: String, CaseIterable { case glass, felt; static let storageKey = "appTheme"; static let debugKey = "HBTheme"; static func effective(stored: String?) -> AppTheme }` (inconnu ou nil → `.glass`).
- `CardStyle.felt` ; `CardStyle.effective(stored:theme:reduceTransparency:supportsLiquidGlass:)` : `.felt` dès que `theme == .felt`, même avec « Réduire la transparence ». `available` et `selectable` ne rendent jamais `.felt`.
- `EnvironmentValues.isFelt: Bool`.
- `FeltPalette` : les couleurs de la spec § 4 en entiers, `static let day`, `static let night`, et `ringFelt(for:)` qui dérive boudin, vagues et vert d'un `RingTheme`.
- `View.themedColorScheme()` : Verre → sombre ; Feutrine → celle du système, même quand le système change pendant que l'app est ouverte (voir `SystemScheme` dans SettingsSheet).
- `View.alwaysOnDark()` : contenu posé sur un voile sombre (carte de jalon) : garde les couleurs du Verre.

- [ ] Essai préalable, court : `Brand.labelOnDark` devient `Color(uiColor: UIColor { traits in … })` avec un trait personnalisé (`UITraitDefinition` + `UITraitBridgedEnvironmentKey`) porté par l'environnement SwiftUI. Vérifier au simulateur que la couleur se résout dans une vue, une feuille, un `Canvas`, un dégradé, et change à chaud. Si le trait ne passe pas partout, repli : couleur dynamique qui lit le thème courant dans un état global, et `.id(theme)` à la racine. Écrire dans le rapport lequel et pourquoi.
- [ ] Tests d'abord : valeurs d'`AppTheme`, matrice de `CardStyle.effective`, contraste de chaque couple texte / fond de la spec § 4 (jour, nuit, cinq anneaux) par la formule WCAG.
- [ ] Tous les jetons `Brand.*` (labels, voiles, filets, accents, pistes, cases vides) ont une valeur jour et nuit sous Feutrine. Les voiles blancs deviennent des voiles d'encre le jour.
- [ ] `.felt` dans `CardSurface` et `GlassSurface` : aplats provisoires aux bonnes couleurs (la matière vient en tâche 2).
- [ ] Preuve que le Verre n'a pas bougé : captures Aujourd'hui, tableau de bord, journal, série avant / après, comparées par pixel (même heure figée, eau figée).

### Task 2: La matière

**Files:** Create `src/marketing/render-theme-felt.cjs`, `HydroBarBrand/Assets.xcassets` ou `HydroBarUI/CardAssets.xcassets` (selon les cibles), `HydroBarBrand/FeltMaterial.swift`, `HydroBarBrand/FeltWallpaper.swift`. Modify `CardSurface.swift`, `Wallpaper.swift` (appelants), `Glass.swift` (GlassIconButton).

**Produces:** `FeltShape` (rayon 26, 18, 14 et capsule), vue `FeltFill(shape, color, grain, stitch: Color?)`, `FeltWallpaperView` (jour / nuit).

- [ ] Préparer avec Playwright, depuis la matière de `felt-store.js`, des masques de bord effiloché en neuf morceaux (bords répétés, pas étirés) pour chaque rayon ; poids total ajouté ≤ 600 Ko.
- [ ] `FeltFill` : aplat, tuile en multiplication selon `grain`, masque de bord, ombre, couture en option. « Augmenter le contraste » : grain 0 sous les textes.
- [ ] Le fond : rendu une fois par taille et par apparence, gardé en mémoire, jamais redessiné pendant un geste.
- [ ] Captures au simulateur, jour et nuit, comparées à la maquette.

### Task 3: L'anneau et l'eau de l'iPhone

**Files:** Create `HydroBarBrand/FeltRingView.swift` (et images du boudin et du rail). Modify `WaterRingView.swift`, `LiveWaterRing`.

- [ ] Le boudin : une image claire, ombrée, aux bords effilochés, teintée, découpée par l'arc animé, bouts ronds. Rail cousu visible sur la part restante. Second tour plus foncé. Bouton jaune d'allure. Vert à l'objectif.
- [ ] L'eau : trois vagues, une couture, mêmes entrées (`WaterRingState`) que le Verre ; à 100 % elle remplit le trou. Le pourcentage reste lisible à tout niveau (contraste mesuré à 0, 5, 30, 50, 75, 100, 130 %).
- [ ] Le pourcentage change de couleur là où l'eau le coupe (deux couches découpées par la surface), ou porte un contour découpé : lisible à 40-60 %.
- [ ] Mesurer au simulateur le coût par image contre le Verre (même méthode pour les deux) ; pas plus du double, sinon simplifier.

### Task 4: Tous les écrans de l'iPhone

**Files:** `HydroBariOS/*`, `HydroBarUI/*+iOS.swift` et vues partagées.

- [ ] Touches, « Maintenir pour ajouter » (remplissage pendant l'appui compris), plaques, pastilles, feuilles, graphiques, calendrier, « Demander », « Cul sec », accueil : passer chaque écran en jour et en nuit, corriger tout blanc ou noir écrit en dur, réserver les coutures à la liste de la spec § 3.
- [ ] Feuilles qui sont des formulaires du système hors Réglages (choix et détail d'un défi, pause de la série, édition d'une touche) : sous la Feutrine, fond du ciel, lignes crème ou nuit ; sous le Verre, rien ne change.
- [ ] Captures de chaque écran, jour et nuit, plus grand texte (AX3) et « Augmenter le contraste ». Planche contact dans build/verif/theme/.

### Task 5: Choisir le thème

**Files:** `HydroBariOS/AppearanceSettingsForm.swift`, `HydroBarUI/OnboardingLayoutStep+iOS.swift`, `HydroBar/AppearanceSettingsCard.swift`, Localizable.xcstrings, `docs/TESTFLIGHT_THEME.md`, README des arguments de débogage dans docs/TESTFLIGHT_IOS.md.

- [ ] iPhone : section « Thème » en tête, deux vignettes au vrai rendu ; sections cachées selon la spec § 1 ; accueil selon § 6. Mac : choix « Thème », et « Style des cartes » seulement sous Verre.
- [ ] Changer de thème garde la page, la feuille ouverte et une saisie en cours.
- [ ] VoiceOver : nom, état choisi. Textes en 9 langues.

### Task 6: Le popover du Mac

**Files:** `HydroBar/MainView.swift`, `HydroBarUI/ProgressRingView.swift`, `HydroBarUI/GlassSurface.swift`, `HydroBarUI/Theme.swift`, vues du popover.

- [ ] Fond, en-tête, anneau (rail, boudin, bouton d'allure), touches, bouton maintenu (NSView), cartes, journal, statistiques, « Demander ». Pas d'eau dans l'anneau du Mac : il n'en a pas aujourd'hui.
- [ ] Le texte au centre de l'anneau et les libellés suivent la spec § 4. Réglages du Mac inchangés.
- [ ] Rendus hors écran jour et nuit par les tests, vérifiés à l'œil ; hauteur du popover inchangée.
