# HydroBar iPhone dans le monde du site : finitions mises de côté

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Traiter tout ce que les revues du sous-projet 1 (plan `2026-12-13-ios-identite-site.md`) ont mis de côté : jetons, doublons, tailles de fichiers, finitions visuelles et de mouvement, accessibilité, tests, pluriels.

**Architecture:** Mêmes règles que le sous-projet 1. Le code propre à l'iPhone vit dans `HydroBariOS/` et `HydroBarBrand/`, et les fichiers partagés ne changent que sous `#if os(iOS)`. **Une seule exception, approuvée par Antoine le 2026-12-13 :** la Task 4 corrige les pluriels du catalogue partagé, ce qui corrige aussi les textes du Mac.

**Tech Stack:** Swift 5, SwiftUI (iOS 18, macOS 15.1), WidgetKit, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-13-ios-identite-site-design.md`.

## Global Constraints

- **Mac inchangé, sauf les pluriels de la Task 4.**
  - Toute modification d'un fichier partagé (`HydroBarUI/`, `HydroBarShared/`, `HydroBarWidget/`, `HydroBarIntents/`, `HydroBarCore/`) passe par `#if os(iOS)`, et la branche Mac reste celle d'avant, à l'octet près.
  - On le prouve avec l'évaluateur `macview.py` du dossier scratchpad de la session : il évalue `os(iOS)` à faux et `os(macOS)` à vrai, et compare les deux versions.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`.
- **`HydroBarBrand/`.** Il n'est membre que de `HydroBariOS` et de `HydroBariOSWidgetExtension`.
- **Tests.** Les 249 tests restent verts. Un test existant ne peut changer que pour en étendre la couverture (Task 3).
- **Couleurs.**
  - Valeurs exactes du § 3 de la spec.
  - Pas de texte blanc sur `#0a84ff`.
  - Le vert n'apparaît qu'à l'objectif atteint.
- **Polices.** Bricolage Grotesque pour les titres et les chiffres, Instrument Sans pour le texte. Toujours avec `relativeTo:`, et des chiffres tabulaires.
- **Mouvement.**
  - La courbe d'interface est `Animation.timingCurve(0.16, 1, 0.3, 1, duration:)` (`Brand.uiCurve`).
  - Le ressort est réservé à l'eau, à la pastille ✓ et aux touches pressées.
  - Avec « Réduire les animations », tout devient instantané et les retours haptiques restent.
  - Rien ne tourne au repos.
- **Thème.** Vitre sombre partout, sauf la feuille Réglages, qui suit le système.
- **Rendu.** Aucun changement visuel non demandé. Chaque tâche compare ses captures à celles d'avant (`build/fix-today.png`, `build/onboarding-*.png`, `build/shot-*.png`).
- **Chaînes.** Réutiliser les clés existantes. Une nouvelle clé reçoit ses 8 traductions dans la même tâche. Le catalogue ne perd rien.
- **Swift.** `SWIFT_VERSION = 5.0`.
- **Langue.** Commentaires et documentation en français.
- **Commits.** Chaque message se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM`.

## Commandes de référence

Identiques à celles du plan `docs/superpowers/plans/2026-12-13-ios-identite-site.md`, section « Commandes de référence » : TEST, TEST_ONE, COUNT, GUARDS, BUILD_APPSTORE, BUILD_IOS, LINT, SIM, SEED, SHOT.

Lanceurs Debug disponibles :
- `-HBScreen today|log|stats|settings|onboarding`
- `-HBTilt <rad>`
- `-HBOnboardingStep N`
- `-HBLog form|undo`
- `-HBStatsAnchor recap|heatmap`

---

### Task 1: Jetons, doublons et tailles de fichiers

**Files:**
- Modify: `HydroBarBrand/BrandPalette.swift`, `HydroBarBrand/WaterRingView.swift` et tous les fichiers iOS qui emploient des `Color.white.opacity(…)` bruts.
- Move: `HydroBariOS/NotificationPlate.swift` vers `HydroBarBrand/NotificationPlate.swift`, si `HydroBarUI` est compilé dans le widget iPhone. Sinon, garder l'emplacement actuel.
- Modify: `HydroBarUI/OnboardingView.swift`, partie iOS seulement.
- Create: `HydroBarUI/StatsComponents+iOS.swift`, sous `#if os(iOS)`, et `HydroBarUI/OnboardingView+iOS.swift`, si c'est faisable.

- [ ] **Step 1: Jetons.**
  - Recenser toutes les opacités de blanc brutes du code iPhone (environ 34). Commande : `grep -rn "white.opacity" src/HydroBar/HydroBariOS src/HydroBar/HydroBarBrand`, plus les branches `#if os(iOS)` de `HydroBarUI/` et `HydroBarWidget/`.
  - Les regrouper en 4 à 6 jetons nommés dans `Brand`, par exemple : `rim` (liseré de vitre), `hairline` (séparateur 12 %), `well` (fond de champ ou de puits, autour de 10 %), `controlFill` (pastille 12 %), `emptyCell` (7 %), `rimPressed`.
  - Chaque valeur reste **identique**. On renomme, on ne change rien au rendu.
  - Les couleurs du 2ᵉ tour d'anneau (`#1f9e45` et `#064f99`, dans `WaterRingView`) deviennent `Brand.goalLap2` et `Brand.waterLap2`.
- [ ] **Step 2: Doublon de plaque.**
  - `OnboardingReminderPlate`, privé dans OnboardingView, est remplacé par `NotificationPlate`.
  - Ajouter à `NotificationPlate` ce qui manque, avec des valeurs par défaut qui gardent l'usage actuel du journal : bouton d'action facultatif (`actionTitle: String? = nil`) et heure facultative à droite du titre.
  - Le rendu des deux écrans doit rester le même : capturer l'accueil étape 3 et le bandeau Annuler, puis comparer.
- [ ] **Step 3: Tailles de fichiers.**
  - **StatsComponents.** Déplacer tout le code uniquement iOS de `StatsComponents.swift` (`StatsFont`, la rampe iOS, `statCardBackground` côté iOS si c'est possible) dans `StatsComponents+iOS.swift`, sous `#if os(iOS)`. La vue Mac de `StatsComponents.swift` doit rester identique à celle de `760e96d`.
  - **OnboardingView.** Si la mise en page iOS peut sortir dans `OnboardingView+iOS.swift` sans changer la vue Mac, c'est-à-dire sans retirer de `private` à une déclaration compilée pour le Mac, le faire. Piste : une vue iOS séparée qui reçoit des liaisons, avec l'état iOS déclaré sous `#if os(iOS)`.
  - Sinon, le dire dans le rapport et laisser l'avertissement de lint.
- [ ] **Step 4: Vérifier.**
  - Lancer BUILD_IOS, BUILD_APPSTORE, TEST et COUNT (249), GUARDS et LINT.
  - Lancer `macview` sur chaque fichier partagé modifié.
  - Prendre les captures `today`, `onboarding` étape 3, `log` (avec `-HBLog undo`) et `stats`, puis comparer avec celles d'avant.
- [ ] **Step 5: Commit** : `iPhone : jetons de vitre, plaque unique, fichiers allégés`.

---

### Task 2: Finitions d'Aujourd'hui, de l'anneau et du mouvement

**Files:** `HydroBarBrand/WaterRingView.swift`, `HydroBariOS/LiveWaterRing.swift`, `HydroBariOS/TodayView.swift`, `HydroBariOS/DropEffect.swift`, `HydroBariOS/PresetKey.swift`, `HydroBariOS/HoldToAddButton.swift`, `HydroBariOS/CelebrationBurst.swift`, `HydroBarCore/SloshPhysics.swift` (et ses tests), `HydroBariOS/HydroBariOSApp.swift` ou la vue racine.

- [ ] **Step 1: Anneau.**
  - **Au-delà de 100 %**, l'eau remplit tout le disque : plus de liseré sombre au bord.
  - **Vagues.** Le rythme de repos (0,4) est appliqué ou supprimé. La spec veut des vagues plus lentes au repos ; rien ne doit tourner au repos.
  - **Pourcentage.** À l'ouverture, il compte jusqu'à sa valeur, en même temps que l'eau qui monte (`Brand.uiCurve(1.0)`), au lieu de sauter. Avec Réduire les animations, il s'affiche directement.
- [ ] **Step 2: Mouvement.**
  - **Tilt résiduel.** `TiltFilter` ne doit plus laisser l'eau penchée d'environ 1° : quand la cible lissée se stabilise dans la zone morte, publier la valeur exacte une fois. Test Core à l'appui.
  - **Débogage.** `-HBTilt` ne doit plus être effacé par le passage en mode économie d'énergie (Debug).
- [ ] **Step 3: Écran.**
  - **Tailles.**
    - Le chevron du journal et la goutte de `DropEffect` passent en tailles relatives (`@ScaledMetric` ou `BrandFonts`).
    - La pastille ✓ se pose sur l'arc, en haut à droite, au lieu du coin du cadre.
  - **Animations.**
    - L'éclaboussure de `DropEffect` utilise `Brand.uiCurve`, et sa fin vérifie l'annulation.
    - `CelebrationBurst` passe de `asyncAfter` à `.task(id:)`.
    - La légende du total anime vraiment sa transition numérique (`.animation(… value:)`, coupée avec Réduire les animations).
    - L'aperçu du journal ne recalcule plus `events.map(\.id)` à chaque rendu. Une ligne qui sort du top 3 sort par le bas (transition asymétrique).
  - **Taille de texte maximale.** L'en-tête est limité, par exemple avec `.dynamicTypeSize(...DynamicTypeSize.accessibility2)` sur le titre et la date. Prendre une capture défilée qui prouve que le journal reste accessible.
  - **Bouton « Maintenir ».** `HoldToAddButton` prend l'échelle 0,97 à l'appui, sans toucher à la logique du geste.
  - **Lancement.** Au premier rendu, un voile bleu marine (la couleur `LaunchBackground`) couvre l'écran puis s'efface en 0,4 s avec `Brand.uiCurve`. Le passage de l'écran de lancement au fond d'écran devient ainsi continu. Avec Réduire les animations : pas de voile.
- [ ] **Step 4: Vérifier.**
  - Lancer BUILD_IOS, TEST et COUNT, GUARDS, BUILD_APPSTORE et LINT.
  - Prendre les captures : `today`, `-HBTilt 0.2`, objectif dépassé (vérifier le bord de l'eau), la plus grande taille de texte en haut puis défilée, et le lancement.
  - Mesurer le CPU au repos : il doit être de 0 %.
- [ ] **Step 5: Commit** : `iPhone : finitions de l'anneau, du mouvement et d'Aujourd'hui`.

---

### Task 3: Finitions de l'accueil, des Réglages, des widgets et des tests

**Files:** `HydroBarUI/OnboardingView.swift` (ou `OnboardingView+iOS.swift`), `HydroBariOS/SettingsSheet.swift`, `HydroBarWidget/HydroBarWidget.swift`, `HydroBariOS/TodayView.swift`, `HydroBarTests/GoalCelebratorTests.swift`.

- [ ] **Step 1: Accueil.**
  - **Champ du poids.** Il a un texte indicatif, par exemple « 70 » en `labelOnDark2` atténué, et un libellé VoiceOver tiré d'une clé existante.
  - **Message des bornes.** Il passe de `.orange` à `Theme.warning`.
  - **Icône de l'aperçu de rappel.** Elle suit la taille de sa tuile : une taille relative bornée, ou une tuile `@ScaledMetric`.
- [ ] **Step 2: Retard.** Le retard affiché dans la légende d'Aujourd'hui (« 59,9 cl de retard ») est arrondi au pas de l'unité : cl entier, 10 ml, 0,1 L, oz entière. Côté iPhone seulement ; la légende partagée du Mac ne change pas.
- [ ] **Step 3: Réglages.** Le thème système est suivi en direct : un observateur de trait (`registerForTraitChanges([UITraitUserInterfaceStyle.self])` via une petite vue UIKit hébergée) remplace ou complète les rafraîchissements actuels. Vérifier en clair et en sombre.
- [ ] **Step 4: Widgets.**
  - **Petit widget.** Le pourcentage et la quantité ne doivent plus se chevaucher : réduire ou décaler la quantité, et vérifier le calcul pour 158 pt.
  - **Moyen widget.** La colonne de droite doit garder au moins 8 pt de marge : resserrer les espacements ou la bande des jours.
  - **Aperçus.** Les `#Preview` restent. Si un rendu PNG est possible, le faire.
- [ ] **Step 5: Tests de `GoalCelebrator`.**
  - Ajouter les cas : objectif à 0 (pas de fête), nouveau jour (la fête se réarme), changement qui ne franchit pas l'objectif (pas de fête).
  - Nettoyer la suite `UserDefaults` à la fin de chaque test (`removePersistentDomain`).
  - TDD : chaque test doit d'abord échouer s'il couvre un comportement nouveau. S'il couvre un comportement existant, le noter.
- [ ] **Step 6: Vérifier.**
  - Lancer BUILD_IOS, TEST et COUNT (249 + nouveaux tests), GUARDS, BUILD_APPSTORE et LINT.
  - Lancer `macview` sur les fichiers partagés.
  - Prendre les captures : accueil étapes 1 et 3, Réglages en clair et en sombre, et `today` en retard.
- [ ] **Step 7: Commit** : `iPhone : finitions de l'accueil, des réglages, des widgets et tests de la fête`.

---

### Task 4: Pluriels et documentation

**Files:** `HydroBarShared/Localizable.xcstrings`, le code qui produit ces chaînes si une variante plurielle l'exige, `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`.

- [ ] **Step 1: Pluriels.**
  - Trouver chaque clé qui produit « 1 jours » et ses semblables. Au minimum, « Objectif atteint %lld jours sur %lld » et « Série actuelle : %lld jours ».
  - Chercher aussi les autres clés `%lld` suivies d'un nom comptable : jours, boissons, verres, rappels.
  - Leur ajouter des variantes plurielles (`variations.plural` du String Catalog : `one`, `other`, et les catégories voulues par chaque langue) dans les 9 langues du catalogue.
  - La source anglaise reçoit aussi `one` et `other`.
  - **Exception approuvée :** ce changement corrige aussi les textes du Mac.
  - Formater avec `json.dump(data, f, ensure_ascii=False, indent=2, separators=(",", " : "))`. Le catalogue ne perd rien : compter les clés avant et après.
  - Si une chaîne est construite dans le code d'une façon qui empêche les pluriels (concaténation), la corriger sous `#if os(iOS)` seulement si elle est propre à l'iPhone. Si elle est partagée, la corriger pour les deux, au titre de la même exception, et le dire.
- [ ] **Step 2: Documentation.**
  - Le point 3 de `docs/README.md` et la puce de `docs/ROADMAP_FONCTIONNALITES.md` deviennent de courtes listes lisibles. Le contenu reste le même.
  - Ajouter une ligne « finitions faites » pour ce lot.
- [ ] **Step 3: Vérifier.**
  - Lancer le script des traductions manquantes du plan d'origine (Task 10, Step 1). Expected : aucune sortie.
  - Lancer BUILD_IOS, BUILD_APPSTORE, TEST et COUNT, GUARDS et LINT.
  - Prendre la capture `-HBStatsAnchor recap` avec SEED, et vérifier « 1 jour » au singulier si les données le donnent.
- [ ] **Step 4: Commit** : `Pluriels corrects (iPhone et Mac) et documentation allégée`.
