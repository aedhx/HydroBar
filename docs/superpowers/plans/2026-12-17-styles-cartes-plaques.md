# Styles de cartes et plaque unique — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** une primitive de surface à trois niveaux et quatre styles (Vitre, Liquide, Plein, Contour) appliqués à toutes les cartes de l'iPhone et du popover Mac, un réglage « Apparence », et une plaque unique sous l'anneau.

**Architecture:** `CardStyle` (Core, pur) décide du style effectif ; une clé d'environnement `\.cardStyle` (HydroBarUI) le porte depuis la racine ; `cardSurface(_:tint:)` (HydroBarBrand, iPhone) et `GlassSurface` (Mac) le dessinent. `PlateView` (HydroBariOS) remplace les plaques sous l'anneau.

**Tech Stack:** Swift 5 mode, SwiftUI, iOS 18.0 / macOS 15.1, Xcode 27, Swift Testing (hébergé dans l'app Mac).

**Spec:** `docs/superpowers/specs/2026-12-17-styles-cartes-plaques-design.md` — la lire en entier avant chaque tâche ; elle fait foi sur les valeurs.

## Global Constraints

- Branche `aedhx/ios-sensations` ; vérifier `git branch --show-current` avant chaque commit. Ne jamais `git stash` nu. Ne jamais `cd` vers un autre checkout. Ne pas commiter `.superpowers/` ni `build/`. Trailer : `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Dossiers synchronisés : ne jamais éditer `project.pbxproj` ; un nouveau fichier dans le bon dossier est compilé automatiquement.
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. HydroBarUI compile pour iOS et macOS. HydroBarBrand est iPhone + widget seulement.
- SwiftLint : file_length 600, type_body_length 400, line_length 160. `swiftlint lint --quiet <fichiers>` doit rendre 0.
- Chaînes : 9 langues dans `src/HydroBar/HydroBarShared/Localizable.xcstrings`, ajoutées via `python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < entries.json` (lire l'en-tête du script pour le format). Français en vouvoiement, U+202F avant ; : ? ! %. Clés en anglais.
- Ne JAMAIS lancer l'app Mac Debug. Ne jamais afficher de valeur DEVELOPMENT_TEAM.
- Commandes (depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, sandbox désactivé) :
  - TEST : `xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"` (ajouter `-only-testing:HydroBarTests/<Suite>` pour une suite).
  - BUILD iPhone : `xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"`.
  - GARDES : `bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh`.
- Les rendus Vitre existants restent identiques au pixel près, sauf les rayons unifiés (§ 2) et la suppression de l'ombre sur `plate`/`pill`.
- Le widget, les touches de presets (`PresetKey`, `PresetKeyRows` hors surbrillance de la tâche 7) et les panneaux `Brand.inset` ne changent pas.

---

### Task 1: `CardStyle` (Core) et niveaux de surface

**Files:**
- Create: `src/HydroBar/HydroBarCore/CardStyle.swift`
- Create: `src/HydroBar/HydroBarUI/CardStyleEnvironment.swift`
- Test: `src/HydroBar/HydroBarTests/CardStyleTests.swift`

**Interfaces — Produces:**
- `enum CardStyle: String, CaseIterable { case glass, liquid, solid, outline }`
- `CardStyle.storageKey = "cardStyle"`, `CardStyle.debugKey = "HBCardStyle"`
- `static func effective(stored: String?, reduceTransparency: Bool, supportsLiquidGlass: Bool) -> CardStyle`
- `static func available(supportsLiquidGlass: Bool) -> [CardStyle]` (sans `.liquid` si non supporté, ordre glass, liquid, solid, outline)
- `enum SurfaceLevel { case card, plate, pill }`, `enum SurfaceTint { case neutral, deep, goal, raised }` (HydroBarCore, purs)
- HydroBarUI : `extension EnvironmentValues { var cardStyle: CardStyle }` (défaut `.glass`) ; `enum LiquidGlass { static var isSupported: Bool }` (vrai seulement si compilé avec `compiler(>=6.2)` et `#available(iOS 26, macOS 26, *)`) ; `struct CardStyleRoot: ViewModifier` qui lit `@AppStorage(CardStyle.storageKey)`, en Debug `UserDefaults.standard.string(forKey: CardStyle.debugKey)` en priorité, et `@Environment(\.accessibilityReduceTransparency)`, puis pose `.environment(\.cardStyle, CardStyle.effective(...))`.

- [ ] **Step 1: tests (RED)** — `CardStyleTests` :

```swift
import Testing
import Foundation
@testable import HydroBar

@Suite struct CardStyleTests {
    @Test func defaultsToGlass() {
        #expect(CardStyle.effective(stored: nil, reduceTransparency: false, supportsLiquidGlass: true) == .glass)
        #expect(CardStyle.effective(stored: "chrome", reduceTransparency: false, supportsLiquidGlass: true) == .glass)
    }
    @Test func keepsTheStoredStyle() {
        #expect(CardStyle.effective(stored: "outline", reduceTransparency: false, supportsLiquidGlass: false) == .outline)
        #expect(CardStyle.effective(stored: "liquid", reduceTransparency: false, supportsLiquidGlass: true) == .liquid)
    }
    @Test func reduceTransparencyForcesSolid() {
        for style in CardStyle.allCases {
            #expect(CardStyle.effective(stored: style.rawValue, reduceTransparency: true, supportsLiquidGlass: true) == .solid)
        }
    }
    @Test func liquidFallsBackToGlassWithoutLiquidGlass() {
        #expect(CardStyle.effective(stored: "liquid", reduceTransparency: false, supportsLiquidGlass: false) == .glass)
    }
    @Test func availableHidesLiquidWithoutSupport() {
        #expect(CardStyle.available(supportsLiquidGlass: false) == [.glass, .solid, .outline])
        #expect(CardStyle.available(supportsLiquidGlass: true) == [.glass, .liquid, .solid, .outline])
    }
    @Test func theStyleStaysOnTheDevice() {
        #expect(SyncedSettings.registry[CardStyle.storageKey] == nil)
    }
}
```

- [ ] **Step 2:** lancer la suite, constater l'échec de compilation.
- [ ] **Step 3:** écrire `CardStyle.swift` (en-tête en français comme les autres fichiers du Core, renvoi à la spec § 3) et `CardStyleEnvironment.swift`. Pour `LiquidGlass.isSupported`, reprendre exactement la garde de `PresetSurface` (`src/HydroBar/HydroBarUI/TodayComponents.swift:13-30`).
- [ ] **Step 4:** suite verte ; GARDES ; lint ; commit « Styles de cartes : CardStyle et style effectif ».

---

### Task 2: surface iPhone et migration de `glassPane`

**Files:**
- Create: `src/HydroBar/HydroBarBrand/CardSurface.swift`
- Modify: `src/HydroBar/HydroBarBrand/Glass.swift` (retirer `glassPane`/`GlassPaneModifier`/`GlassStyle` une fois tous les appels migrés ; garder `GlassIconButton` et `PressableStyle`)
- Modify: tous les appels de `glassPane(` et `statCardBackground(` (iPhone) : `TodayView.swift` (carte de l'anneau), `GoalBonusPlate.swift`, `NotificationPlate.swift`, `DayDetailSheet.swift`, `TodayLogSheet.swift`, `OnboardingView+iOS.swift`, `HydroBarUI/StatsComponents+iOS.swift`, et tout autre site trouvé par `grep -rn "glassPane(\|statCardBackground(" src/HydroBar`.
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` : `.modifier(CardStyleRoot())` sur la vue racine de `RootView` ET sur le contenu de chaque `fullScreenCover`/feuille posée à la racine s'ils n'héritent pas (l'environnement se propage aux feuilles SwiftUI ; vérifier l'accueil).

**Interfaces:**
- Consumes: Task 1.
- Produces: `extension View { func cardSurface(_ level: SurfaceLevel, tint: SurfaceTint = .neutral) -> some View }` (HydroBarBrand), qui lit `@Environment(\.cardStyle)`. Rayons : card 26, plate 18, pill = `Capsule`. Rendus exacts par style : spec § 3. Pour Vitre, reprendre le code actuel de `GlassPaneModifier` (matériau + teinte en fond hors découpage, filet `Brand.rim` + reflet en overlay), avec l'ombre seulement pour `.card`. Niveau `pill` en Vitre : `Capsule().fill(Brand.glassControl)` + `strokeBorder(Brand.glassControlRim, 1)`. Liquide : `glassEffect(.regular.tint(<teinte opaque de la table Plein> .opacity(0.25)), in: forme)` sous la garde `compiler(>=6.2)` + `#available(iOS 26, *)`, sinon rendu Vitre. Ajouter les couleurs Plein/Contour comme constantes nommées dans une `extension Brand` du même fichier (commentées).

Correspondance des appels : `glassPane(.dark)`/défaut → `.card`, `.neutral` ; `.deep` → `.card`, `.deep` ; `.goal` → `.card`, `.goal` ; `glassPane(.plate, 18)` → `.plate`, `.raised` ; `NotificationPlate` aperçu (`.plate`, 22) → `.plate`, `.raised` ; `statCardBackground()` → `.card`, `.neutral` (sections) — les cartes KPI passent à `.plate` (`KPICardView` iOS). La carte de l'anneau passe de 30 à 26 (voulu, spec § 2).

- [ ] **Step 1:** écrire `CardSurface.swift`.
- [ ] **Step 2:** migrer chaque appel, poser `CardStyleRoot` à la racine, supprimer `glassPane`.
- [ ] **Step 3:** BUILD iPhone ; TEST complet (aucune régression) ; lint des fichiers touchés ; commit « Styles de cartes : surface iPhone à trois niveaux ».
- [ ] **Step 4 (vérification visuelle, facultative mais recommandée):** sur simulateur, `xcrun simctl launch booted com.adxcool.HydroBar -HBCardStyle solid` puis capture, pour chacun des 4 styles ; joindre les chemins des captures au rapport.

---

### Task 3: fonds dessinés à la main sur iPhone

**Files (Modify):**
- `src/HydroBar/HydroBariOS/TodayDrinksRow.swift` (~l. 32, 53-54 : fond `Brand.glassControl` rayon 22 → `.cardSurface(.plate, tint: .raised)` ; vérifier que le contenu garde son padding)
- `src/HydroBar/HydroBariOS/ChallengeCard.swift` (`PillSurface`, ~l. 117-137 → `.cardSurface(.pill)`)
- `src/HydroBar/HydroBariOS/TodayView+Pane.swift` (pastille du type de jour ~l. 63 → `.cardSurface(.pill)` ; NE PAS toucher les panneaux `Brand.inset`)
- `src/HydroBar/HydroBarUI/YearAndMonthViews.swift` (récap mensuel : rayon 22 → 26, dégradé conservé)
- Tout autre fond de carte inline iPhone trouvé par `grep -rn "RoundedRectangle(cornerRadius: \(22\|30\|26\)" src/HydroBar/HydroBariOS src/HydroBar/HydroBarUI` qui n'est ni un `Brand.inset`, ni une touche, ni un widget : migrer et lister dans le rapport ce qui a été migré et ce qui a été laissé (avec la raison).

- [ ] **Step 1:** migrer. **Step 2:** BUILD iPhone, TEST, lint. **Step 3:** commit « Styles de cartes : fonds iPhone sur la surface commune ».

---

### Task 4: Mac

**Files (Modify):**
- `src/HydroBar/HydroBar/SettingsView.swift` (`GlassSurface` lit `@Environment(\.cardStyle)` ; rendus spec § 4 ; Vitre = code actuel à l'identique)
- `src/HydroBar/HydroBar/ChallengeCardMac.swift` (~l. 57, fond inline → `GlassSurface()` rayon 12)
- `src/HydroBar/HydroBarUI/KPICardView.swift` (branche Mac ~l. 94-99 → `GlassSurface` n'est pas dans HydroBarUI : créer dans HydroBarUI un `MacCardSurface` ou déplacer `GlassSurface` dans HydroBarUI sous `#if os(macOS)` ; choisir le déplacement, `SettingsCard` reste dans le target Mac)
- `src/HydroBar/HydroBarUI/StatisticsView.swift` (carte de série Mac ~l. 287-303 : le dégradé reste ; en Contour, seul un filet ; en Plein, le dégradé reste aussi)
- `src/HydroBar/HydroBar/MainView.swift` : `.modifier(CardStyleRoot())` sur la racine du popover.
- `PresetSuggestionBanner` (HydroBarUI) : inchangé.

- [ ] **Step 1:** implémenter. **Step 2:** build Mac via TEST complet (l'app Mac héberge les tests) ; lint. **Step 3:** commit « Styles de cartes : popover Mac ».

---

### Task 5: réglage « Apparence » (iPhone et Mac)

**Files:**
- Create: `src/HydroBar/HydroBariOS/AppearanceSettingsForm.swift`
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift` (dernière ligne de la première section : `NavigationLink` « Appearance », icône `paintbrush.fill`)
- Create: `src/HydroBar/HydroBar/AppearanceSettingsCard.swift` ; Modify: `src/HydroBar/HydroBar/GeneralSettingsPage.swift` (insérer la carte après la carte de la barre des menus)
- Create: `src/HydroBar/HydroBarUI/CardStyleText.swift` (`static func name(_ style: CardStyle) -> String`, `static let reducedTransparencyFooter: String`)
- Strings (9 langues) : "Appearance" (fr « Apparence »), "Card Style" (fr « Style des cartes »), "Glass" (« Vitre »), "Liquid" (« Liquide »), "Solid" (« Plein »), "Outline" (« Contour »), "Reduce Transparency is on: the Solid style applies." (fr « Réduire la transparence est activé : le style Plein s'applique. » avec U+202F avant « : »).
- Test: `src/HydroBar/HydroBarTests/CardStyleTextTests.swift` (chaque style a un nom non vide et distinct).

**iPhone :** page `Form` ; une `Section` titrée « Style des cartes » contenant une rangée (`HStack`, ou `LazyVGrid` 2 colonnes aux grandes tailles de texte) de vignettes boutons pour `CardStyle.available(supportsLiquidGlass: LiquidGlass.isSupported)`. Vignette : `WallpaperView()` découpé en rectangle continu rayon 14, 96 pt de haut, avec dedans une mini carte `cardSurface(.plate)` forcée au style de la vignette via `.environment(\.cardStyle, style)` ; nom dessous ; sélection = contour `Brand.water` 2 pt + `checkmark.circle.fill`. Écrit `@AppStorage(CardStyle.storageKey)`. Pied : le texte « Réduire la transparence… » seulement si `accessibilityReduceTransparency`. Accessibilité : chaque vignette est un bouton avec le nom et le trait `.isSelected`. La sélection joue `.gatedSensoryFeedback(.selection, …)` comme `RootView`.

**Mac :** `SettingsCard` titrée « Appearance » avec un `Picker` « Style des cartes » en `.radioGroup` sur `available(...)`, liée à `@AppStorage(CardStyle.storageKey)` ; même pied conditionnel.

- [ ] Steps : test RED → implémentation → TEST, BUILD iPhone, lint → commit « Styles de cartes : réglage Apparence ».

---

### Task 6: `PlateView` et plaque d'objectif adaptatif

**Files:**
- Create: `src/HydroBar/HydroBariOS/PlateView.swift`
- Modify: `src/HydroBar/HydroBariOS/GoalBonusPlate.swift` (corps réécrit avec `PlateView` ; `WeatherAttributionView` reste dans ce fichier, inchangée ; `PlatePill` supprimé s'il n'a plus d'usage)
- Modify: `src/HydroBar/HydroBarCore/GoalBonus.swift` : ajouter `static func title(for item: Item) -> String`, `static func question(for item: Item, format: (Double) -> String) -> String`, `static func actionTitle(for item: Item, format: (Double) -> String) -> String`. Garder `prompt(for:format:)` s'il a d'autres appels (grep), sinon le retirer avec sa chaîne.
- Strings : "%@ workout" (fr « Séance de %@ »), "Up to %@" (fr « Jusqu'à %@ », commentaire : la plus haute température du jour), "Add %@ to today's goal?" (fr « Ajouter %@ à l'objectif d'aujourd'hui ? » avec U+202F), "Add %@" existe déjà (le réutiliser). 9 langues.
- Test: ajouter à `src/HydroBar/HydroBarTests/GoalBonusTests.swift` : titre séance (« 45 min » dans le titre), titre chaleur (température dans le titre), question et action contiennent la quantité formatée.

**`PlateView` (spec § 6) :**

```swift
struct PlateView<Extra: View>: View {
    let symbol: String
    let symbolColor: Color
    let title: String
    let message: String
    let actionTitle: String
    let onAction: () -> Void
    let onDismiss: () -> Void
    @ViewBuilder var extra: () -> Extra
    // + init sans `extra` (EmptyView) via extension where Extra == EmptyView
}
```

- Disposition : `VStack(alignment: .leading, spacing: 10)` { `HStack(alignment: .top, spacing: 12)` { icône 34 pt (`Circle().fill(Brand.pillFill)`), `VStack(alignment: .leading, spacing: 1)` { titre `BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline)` `Brand.labelOnDark` ; phrase `BrandFonts.text(13.5, relativeTo: .footnote)` `Brand.labelOnDark2` }, `Spacer`, bouton ✕ (glyphe `xmark` 12 pt semibold dans un cercle 26 pt `Color.white.opacity(0.10)`, `frame(44x44)` + `contentShape`, `accessibilityLabel` = "No Thanks") }, `extra()`, bouton d'action pleine largeur (`BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline)`, `frame(maxWidth: .infinity, minHeight: 44)`, `RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.action)`, `PressableStyle`) }, `.padding(.init(top: 12, leading: 14, bottom: 12, trailing: 8))`, `.cardSurface(.plate, tint: .raised)`.
- Glisser : `DragGesture(minimumDistance: 12)` horizontal seulement (ignorer si `abs(dx) < abs(dy)`), `offset(x: min(0, dx))` ; à la fin, si `dx < -80` ou `predictedEndTranslation.width < -160` → `HapticsService.shared.play(HapticPatterns.undo)` puis `onDismiss()` ; sinon retour à 0 avec `Brand.springy` (sans animation si `reduceMotion`). `.accessibilityAction(named: Text("No Thanks", comment: …)) { onDismiss() }`.
- `GoalBonusPlate` : symbole `figure.run` / `thermometer.sun.fill`, couleur `Brand.waterLight` (séance) ou orange système (chaleur) ; `extra` = `WeatherAttributionView()` si chaleur.

- [ ] Steps : tests RED → implémentation → TEST, BUILD iPhone, lint → commit « Plaques : composant unique et objectif adaptatif ».

---

### Task 7: suggestion de touche (iPhone) et touche visée

**Files:**
- Create: `src/HydroBar/HydroBariOS/PresetSuggestionPlate.swift` (utilise `PlateView` ; symbole `sparkles`, `Brand.waterLight`)
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (~l. 238 : `PresetSuggestionBanner` → `PresetSuggestionPlate` sur iPhone seulement ; attention à la limite de 400 lignes du corps de `TodayView` — si dépassée, déplacer du code dans une extension du même fichier, comme `isCalm` en fin de fichier)
- Modify: `src/HydroBar/HydroBariOS/PresetKeyRows.swift` (paramètre `highlightedIndex: Int?` ; la touche visée porte un overlay `RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Brand.waterLight, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))` et un fond `Brand.waterLight.opacity(0.16)` ; passé depuis `TodayView` quand `shownPlate == .presetSuggestion`)
- Create: `src/HydroBar/HydroBarUI/PresetSuggestionText.swift` : `static func title(amount: String) -> String`, `static func question(replacing: String) -> String`, `static func action(replacing: String) -> String` (réutilise "Replace %@").
- Strings : "%@ comes up often" (fr « %@ revient souvent »), "Make it a key instead of %@?" (fr « En faire une touche à la place de %@ ? », U+202F). 9 langues ; « touche » = le terme des touches de l'iPhone dans le catalogue (vérifier les traductions existantes de « key » côté iPhone, ex. l'éditeur de touche).
- Test: `src/HydroBar/HydroBarTests/PresetSuggestionTextTests.swift` (les quantités apparaissent dans chaque texte).

- [ ] Steps : tests RED → implémentation → TEST, BUILD iPhone, lint → commit « Plaques : suggestion de touche et touche visée ».

---

### Task 8: « Annuler » d'Aujourd'hui, recette

**Files:**
- Modify: `src/HydroBar/HydroBariOS/AddUndoPlate.swift` : `TodayAddUndo` publie aussi `offeredAt: Date?` et `duration: TimeInterval` (posés dans `offer`) ; la capsule devient `HStack` { `DrinkBadge(drink: manager.drink(withID: event.drinkID ?? DrinkCatalog.waterID), diameter: 32)` (vérifier le nom exact de l'accesseur de boisson du manager), texte, bouton « Undo » inchangé }, `.padding(.leading, 6)`, `.cardSurface(.pill)` ; filet de décompte : overlay en bas, `GeometryReader` + `TimelineView(.animation)` qui dessine un `Capsule` 2 pt `Brand.waterLight` de largeur `largeur × max(0, 1 − écoulé/durée)` ; `accessibilityHidden(true)` sur le filet.
- Modify: `docs/TESTFLIGHT_IOS.md` : nouvelle section « ## 15. Styles de cartes et plaques (spec 2026-12-17) » avant « ## Arguments de lancement de débogage » (vérifier chaque style sur Aujourd'hui, tableau de bord, journal, détail du jour, accueil, popover Mac ; Réduire la transparence → Plein ; Liquide absent sous iOS 18 ; les deux plaques : ✕, glisser, VoiceOver « Non merci », touche visée en pointillé, marque Météo ; « Annuler » : disque, filet sur 5 s / 10 s avec VoiceOver) ; et dans la liste des arguments : `-HBCardStyle glass|liquid|solid|outline`.

- [ ] Steps : implémentation → TEST, BUILD iPhone, lint → commit « Plaques : « Annuler » avec la boisson et le décompte ; recette § 15 ».
