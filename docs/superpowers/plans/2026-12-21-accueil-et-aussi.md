# Accueil « Et aussi », astuces au bon moment et correctifs de fusion — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** corriger trois écarts laissés par la fusion (plaques « Pourquoi » et Soutien au format `PlateView`, série synchronisée en entier, double tape du défi qui attend le médaillon), puis ajouter une cinquième étape « Et aussi » à l'accueil (iPhone et Mac) et trois astuces TipKit au bon moment sur Aujourd'hui (iPhone).

**Architecture:** toute décision testable vit dans HydroBarCore, pure (`ChallengeHapticQueue`, union des jalons dans `SyncedSettings`/`SyncMerge`, `OnboardingStep`, `AppLinks`, `AlsoPage`, `TipRules`/`TipGate`/`TipLedger`). Les textes vivent dans HydroBarUI (`AlsoPageText`, `TipText`), testés sans dépendre de la langue de l'hôte. Les vues restent minces : `PlateView` élargi (HydroBariOS), une page « Et aussi » par plateforme (HydroBarUI pour l'iPhone, HydroBar pour le Mac avec le code QR Core Image), et TipKit seulement dans HydroBariOS.

**Tech Stack:** Swift 5 mode, SwiftUI, TipKit (iOS 18 : `TipGroup`), Core Image (`CIFilter.qrCodeGenerator`, Mac), App Intents (`AppShortcuts.xcstrings`), CloudKit via les fiches `.setting` existantes, Swift Testing hébergé dans l'app Mac, iOS 18.0 / macOS 15.1, Xcode 27.

**Spec:** `docs/superpowers/specs/2026-12-21-accueil-et-aussi-design.md` — la lire en entier avant chaque tâche, § 7 compris (correctifs de fusion). Les écarts ci-dessous priment sur la spec.

## Écarts à la spec

Chaque hypothèse de la spec a été vérifiée dans le code (HEAD 26a7d96). Là où elle ne tient pas, le plan retient la solution la plus proche de son intention :

1. **Pas de page Défis dans le pager.** `RootView` n'a que Aujourd'hui et Tableau de bord ; `SantePage` est une liste de pages des Réglages, pas une page du pager. « Voir les défis » (§ 2.3) termine l'accueil puis ouvre **la feuille de choix des défis** (le contenu de Réglages › Défis, la même feuille que « Choisir un défi » de la pastille), extraite en `ChallengeChooserSheet`.
2. **Mac : pas de page Défis dans le popover.** Le popover n'a que la pastille du défi en cours (`ChallengeCardMac`) ; on choisit un défi dans Réglages › Hydratation (carte `ChallengesSettingsCard`). La carte Mac dit donc « Dans Réglages, page Hydratation. » au lieu de « Dans le popover, page Défis. »
3. **Les défis durent une semaine** (`Challenge.length` = 7, pied de Réglages › Défis : « un défi à la fois, pour une semaine »), et le nom catalogue de `noSoda` est « Sans soda ». Texte : « Des défis d'une semaine, à votre rythme. Par exemple : « Sans soda ». » (nom tiré de `ChallengeText.name(.noSoda)`).
4. **La phrase Siri n'est pas traduite.** `HydroBarShortcuts` déclare ses phrases en anglais seulement et il n'existe aucun `AppShortcuts.xcstrings` : Apple ne traduit rien de lui-même. Le plan ajoute `HydroBarIntents/AppShortcuts.xcstrings` (les cinq phrases, 9 langues) et un test garde la phrase citée (« Ajoute de l'eau dans HydroBar ») identique, langue par langue, à la phrase déclarée.
5. **Mac « Partout », vérifié :** raccourcis clavier globaux (`GlobalHotkeyManager`), widget du bureau à boutons interactifs, app Raccourcis, Siri. Le Centre de contrôle du Mac (`AddWaterControl`) n'existe que sous macOS 26 : il n'est pas cité. Texte : « Ajoutez un verre avec un raccourci clavier, le widget du bureau, l'app Raccourcis ou Siri. »
6. **Une prise ne dit pas d'où elle vient** (`IntakeEvent` n'a pas de source). « Prise venue du widget, de la commande ou de Siri » et « prises ajoutées dans l'app » sont relevées dans un registre local (`TipLedger`) : `applyPendingWidgetDrinks` (widget et Centre de contrôle), `LogWaterIntent`/`LogPresetIntent` (Siri, Raccourcis) et `TodayView.didAdd` (touches et ajout maintenu). « Défi déjà commencé » = défi actif, historique non vide, ou drapeau posé par `startChallenge` (l'abandon efface le défi actif sans laisser de trace).
7. **Le « calme » de la demande d'avis ne couvre ni les plaques ni la fête.** `isCalm` vérifie feuilles, Modifier, ajout maintenu, plaque « Annuler », premier plan et médaillon. La porte des astuces (`TipGate`) ajoute : aucune plaque ponctuelle ni note de sécurité à l'écran, et 60 s de calme après la fête de l'objectif.
8. **La mention Soutien n'enregistre qu'un booléen** (`supportNudgeShown`). On ajoute son jour d'affichage (`supportNudgeShownDay`, local) pour « pas d'astuce le jour de la mention ».
9. **Emplacement des astuces :** pas de `popoverTip` (rien d'ancré qui ne bouge pas dans la vitre qui défile) ; une `TipView` sous l'anneau, avant les blocs, une seule à la fois (`TipGroup(.firstAvailable)`). L'astuce Défis porte l'action « Voir les défis » (même feuille qu'au point 1) ; la toucher l'invalide.
10. **`-HBTips show` montre les trois astuces ensemble** (contrôle de texte et de mise en page), hors porte et hors fréquence. Dans ce mode TipKit remontre aussi les astuces fermées : « × la fait disparaître pour de bon » se vérifie sans l'argument (recette § 17).
11. **`-HBOnboardingStep` marche aussi sur Mac** (1 à 5) : `applyDebugStep` sort du bloc iPhone.
12. **Mac sans compte iCloud :** « Connectez-vous à iCloud dans Réglages Système pour synchroniser. » (le Mac n'a pas d'app Réglages) ; iPhone : « … dans Réglages … » (nom de l'app, sans article).

## Global Constraints

- Répertoire : `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Branche `aedhx/ios-integration` ; vérifier `git branch --show-current` avant chaque commit. Ne jamais changer de branche. Ne jamais `git stash` nu. Ne jamais `cd` vers un autre checkout. Ne pas commiter `.superpowers/` ni `build/`.
- Commits en français, terminés par le trailer `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Ne jamais lancer l'app Mac** (ni Debug ni Release). Le simulateur iPhone est permis.
- Dossiers synchronisés : **ne jamais éditer `project.pbxproj`** ; un fichier posé dans le bon dossier entre dans les bonnes cibles (HydroBarCore, HydroBarUI, HydroBarShared, HydroBarIntents, HydroBarSync → les deux apps ; HydroBariOS → iPhone ; HydroBar → Mac ; HydroBarTests → tests).
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. **TipKit et Core Image hors de HydroBarCore** (TipKit dans HydroBariOS seulement, Core Image dans HydroBar seulement).
- SwiftLint (`/opt/homebrew/bin/swiftlint`, config `src/HydroBar/.swiftlint.yml`) : file_length 600, type_body_length 400 (`TodayView` est à la limite : tout ajout passe dans une extension d'un autre fichier, `TodayView.swift` ne gagne au plus qu'une ligne par appel), line_length 160. HydroBariOS n'est pas dans `included` : lancer `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml <fichiers>` sur les fichiers touchés hors HydroBariOS, rien de nouveau ne doit apparaître (les avertissements existants de `OnboardingView+iOS.swift`, déjà au-dessus de 600 lignes, restent).
- Chaînes : `src/HydroBar/HydroBarShared/Localizable.xcstrings`, clés en anglais, 9 langues (en source + de, es, fr, it, ja, nl, pt, zh-Hans). Ajout par `python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < fichier.json` (liste d'objets `{"key","comment","de","es","fr","it","ja","nl","pt","zh-Hans"}`). Français au vouvoiement, **U+202F avant ; : ? ! %** (écrit ` ` dans le JSON), apostrophe droite, guillemets « %@ » avec espaces ordinaires comme le reste du catalogue. Les autres langues tutoient comme le catalogue (du, tú, tu, je, você). Les fichiers JSON d'entrée vont dans `build/strings/` (non versionné).
- Tests de texte : jamais de chaîne attendue dans la langue de l'hôte ; comparer des chaînes localisées entre elles, ou relire le catalogue (`SourceCatalog`, tâche 1).
- Nouveaux fichiers de test : `@Suite struct <Nom>Tests` pour pouvoir viser la suite.
- Commandes (depuis le répertoire, sandbox désactivé) :
  - **TEST** : `xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"` ; une suite : ajouter `-only-testing:HydroBarTests/<Suite>`.
  - **COMPTE** : `xcrun xcresulttool get test-results summary --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'`
  - **IOS** : `xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"`
  - **GARDES** : `bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh`
  - **SIM** (contrôle visuel iPhone, après IOS) :
    ```bash
    DEV=$(xcrun simctl list devices | grep -m1 "iPhone 18 Pro (" | grep -oE '[0-9A-F-]{36}')
    xcrun simctl boot $DEV 2>/dev/null || true
    xcrun simctl install $DEV build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app
    # puis, par écran : xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar <arguments> && sleep 4
    #                   xcrun simctl io $DEV screenshot build/shot-<nom>.png   (lire la capture avec Read)
    ```
- Base : 862 tests passent à HEAD 26a7d96. Relever COMPTE avant la tâche 1 ; chaque tâche annonce le nombre de tests qu'elle ajoute.
- Recette : chaque point vérifiable à la main va dans `docs/TESTFLIGHT_IOS.md` § 17 (tâche 9), avec les nouveaux arguments `-HBTips show|reset` et `-HBOnboardingStep 5`.

---

### Task 1: Plaques « Pourquoi » et Soutien sur `PlateView` (correctif a)

**Files:**
- Modify: `src/HydroBar/HydroBariOS/PlateView.swift` (bouton d'action facultatif, libellé de ✕ réglable, init explicite)
- Modify: `src/HydroBar/HydroBariOS/UsageReasonPrompt.swift` (réécrit sur `PlateView`)
- Modify: `src/HydroBar/HydroBariOS/SupportNudgeCard.swift` (réécrit sur `PlateView`)
- Modify: `src/HydroBar/HydroBarUI/UsageReasonText.swift` (ajout `plateMessage`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (3 clés ajoutées, 2 retirées)
- Create: `src/HydroBar/HydroBarTests/LocalizationCatalogTests.swift` (aide `SourceCatalog` + tests)

**Interfaces:**
- Consumes: `PlateView` (HydroBariOS), `UsageReason.allCases`/`.label`, `manager.setUsageReason(_:)`, `manager.markUsageReasonAsked()`, `UsageReasonText.question`/`.later`.
- Produces:
  - `PlateView.init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String?, onAction: @escaping () -> Void, onDismiss: @escaping () -> Void, dismissTitle: String? = nil, @ViewBuilder extra: @escaping () -> Extra)` et la variante `Extra == EmptyView` sans `extra`. `actionTitle: nil` → pas de bouton pleine largeur. `dismissTitle` → libellé VoiceOver de ✕ et de l'action d'accessibilité (défaut « No Thanks »).
  - `UsageReasonText.plateMessage: String`.
  - `enum SourceCatalog` (tests) : `root: URL`, `languages: [String]`, `localizable: String`, `appShortcuts: String`, `isReadable: Bool`, `strings(_ path: String) -> [String: Any]`, `value(_ strings: [String: Any], key: String, language: String) -> String?`, `hasFrenchSpacing(_ text: String) -> Bool`, `source(_ path: String) -> String`.
  - API des deux vues inchangée : `UsageReasonPrompt(manager:)`, `SupportNudgeCard(onDiscover:onDismiss:)` ; `TodayView+Invitations.swift` et l'ordre de `TodayPlate` ne bougent pas.

- [ ] **Step 1: Écrire les tests (RED)** — créer `src/HydroBar/HydroBarTests/LocalizationCatalogTests.swift` :

```swift
//
//  LocalizationCatalogTests.swift
//  HydroBarTests
//
//  Les catalogues de chaînes relus depuis les sources, comme HydratedSumsTests
//  relit le code : traductions présentes et typographie française, sans
//  dépendre de la langue de l'hôte. `SourceCatalog` sert aussi aux autres
//  tests de textes.
//

import Testing
import Foundation
@testable import HydroBar

enum SourceCatalog {
    /// `src/HydroBar`.
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    static let languages = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]
    static let localizable = "HydroBarShared/Localizable.xcstrings"
    static let appShortcuts = "HydroBarIntents/AppShortcuts.xcstrings"

    static var isReadable: Bool {
        FileManager.default.isReadableFile(atPath: root.appendingPathComponent(localizable).path)
    }

    static func strings(_ path: String) -> [String: Any] {
        guard let data = try? Data(contentsOf: root.appendingPathComponent(path)),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = object["strings"] as? [String: Any]
        else { return [:] }
        return strings
    }

    static func value(_ strings: [String: Any], key: String, language: String) -> String? {
        let entry = strings[key] as? [String: Any]
        let localizations = entry?["localizations"] as? [String: Any]
        let unit = (localizations?[language] as? [String: Any])?["stringUnit"] as? [String: Any]
        return unit?["value"] as? String
    }

    /// Chaque ; : ? ! est précédé d'une espace fine insécable (U+202F).
    static func hasFrenchSpacing(_ text: String) -> Bool {
        var previous: Character?
        for character in text {
            if ";:?!".contains(character), previous != "\u{202F}" { return false }
            previous = character
        }
        return true
    }

    static func source(_ path: String) -> String {
        (try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)) ?? ""
    }
}

@Suite struct LocalizationCatalogTests {
    static let plateKeys = [
        "One tap is enough. You can change it later in Settings.",
        "7 days with HydroBar",
        "HydroBar is free: if it helps you, you can support it.",
    ]

    @Test func frenchSpacingCheckWorks() {
        #expect(SourceCatalog.hasFrenchSpacing("Gratuit\u{202F}: oui\u{202F}!"))
        #expect(!SourceCatalog.hasFrenchSpacing("Gratuit : oui"))
        #expect(!SourceCatalog.hasFrenchSpacing("Gratuit: oui"))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func plateStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.plateKeys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func oldSupportCardStringsAreGone() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        #expect(strings["You've been drinking regularly for 7 days. HydroBar is free: if it helps you, you can support it."] == nil)
        #expect(strings["No thanks"] == nil)
        #expect(strings["No Thanks"] != nil)
    }

    /// Les deux plaques passent par le composant commun (spec § 7 a).
    @Test(.enabled(if: SourceCatalog.isReadable))
    func reasonAndSupportPlatesUseThePlateView() {
        for file in ["HydroBariOS/UsageReasonPrompt.swift", "HydroBariOS/SupportNudgeCard.swift"] {
            let source = SourceCatalog.source(file)
            #expect(source.contains("PlateView("), "\(file)")
            #expect(!source.contains("Theme.presetFill"), "\(file)")
        }
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/LocalizationCatalogTests`
Expected: `TEST FAILED` ; `plateStringsAreTranslated`, `oldSupportCardStringsAreGone` et `reasonAndSupportPlatesUseThePlateView` en ✘ (`frenchSpacingCheckWorks` passe).

- [ ] **Step 3: Élargir `PlateView`** — dans `src/HydroBar/HydroBariOS/PlateView.swift` :

Remplacer le commentaire d'en-tête par :

```swift
//
//  PlateView.swift
//  HydroBariOS
//
//  La plaque unique de l'iPhone (spec Cartes et plaques § 6) : icône, titre,
//  phrase, ✕, contenu en plus et un bouton d'action pleine largeur. Se
//  balaie vers la gauche pour l'écarter. La plaque « Pourquoi » n'a pas de
//  bouton d'action : ses cinq choix (le contenu en plus) en tiennent lieu
//  (spec Accueil « Et aussi » § 7 a).
//
```

Remplacer les propriétés et `dismissTitle` (de `let symbol: String` jusqu'à la fin de `private static var dismissTitle`) par :

```swift
    let symbol: String
    let symbolColor: Color
    let title: String
    let message: String
    /// Le bouton pleine largeur ; `nil` quand `extra` porte déjà les choix.
    let actionTitle: String?
    let onAction: () -> Void
    let onDismiss: () -> Void
    /// Ce que VoiceOver dit de ✕ et de l'action d'accessibilité ; « Non merci » par défaut.
    let dismissTitle: String?
    @ViewBuilder var extra: () -> Extra

    /// Décalage en cours de geste : revient seul à 0 si le geste est annulé.
    @GestureState private var dragX: CGFloat = 0
    @GestureState private var isDragging = false
    /// Où le doigt a lâché la plaque écartée : la sortie part de là.
    @State private var dismissX: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String?,
         onAction: @escaping () -> Void, onDismiss: @escaping () -> Void, dismissTitle: String? = nil,
         @ViewBuilder extra: @escaping () -> Extra) {
        self.symbol = symbol
        self.symbolColor = symbolColor
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.onAction = onAction
        self.onDismiss = onDismiss
        self.dismissTitle = dismissTitle
        self.extra = extra
    }

    private static var defaultDismissTitle: String {
        String(localized: "No Thanks", comment: "Preset suggestion: dismiss")
    }

    private var dismissLabel: String { dismissTitle ?? Self.defaultDismissTitle }
```

Dans `body`, remplacer `.accessibilityLabel(Text(verbatim: Self.dismissTitle))` par `.accessibilityLabel(Text(verbatim: dismissLabel))`, `.accessibilityAction(named: Text(verbatim: Self.dismissTitle)) { onDismiss() }` par `.accessibilityAction(named: Text(verbatim: dismissLabel)) { onDismiss() }`, et le bouton d'action :

```swift
            extra()
            if let actionTitle {
                Button(action: onAction) {
                    Text(verbatim: actionTitle)
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.action))
                }
                .buttonStyle(PressableStyle())
                .padding(.trailing, 6)
            }
```

Remplacer l'extension finale par :

```swift
extension PlateView where Extra == EmptyView {
    init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String?,
         onAction: @escaping () -> Void, onDismiss: @escaping () -> Void, dismissTitle: String? = nil) {
        self.init(symbol: symbol, symbolColor: symbolColor, title: title, message: message,
                  actionTitle: actionTitle, onAction: onAction, onDismiss: onDismiss,
                  dismissTitle: dismissTitle) { EmptyView() }
    }
}
```

`GoalBonusPlate` (`... onAction: onAdd, onDismiss: onDismiss) { … }`) et `PresetSuggestionPlate` compilent sans changement.

- [ ] **Step 4: Ajouter `UsageReasonText.plateMessage`** — dans `src/HydroBar/HydroBarUI/UsageReasonText.swift`, après `onboardingSubtitle` :

```swift
    /// Sous la question, sur la plaque d'Aujourd'hui (spec Accueil « Et aussi » § 7 a).
    static var plateMessage: String {
        String(localized: "One tap is enough. You can change it later in Settings.",
               comment: "Today plate: under “What brings you here?”, above the five reasons")
    }
```

- [ ] **Step 5: Réécrire `UsageReasonPrompt`** — remplacer tout `src/HydroBar/HydroBariOS/UsageReasonPrompt.swift` par :

```swift
//
//  UsageReasonPrompt.swift
//  HydroBariOS
//
//  « Qu'est-ce qui vous amène ? » pour qui a passé l'accueil sans cette
//  question (spec onboarding-pourquoi § 5), au format commun des plaques
//  (spec Accueil « Et aussi » § 7 a) : icône, titre, phrase, ✕, et les cinq
//  raisons pleine largeur à la place du bouton d'action. Un tap enregistre
//  la raison et ne touche à aucun réglage, même pour « juste voir » : elle
//  ne sert qu'au rappel. ✕ et le balayage valent « Plus tard » : la plaque
//  s'écarte pour de bon ; la raison reste modifiable dans Réglages.
//

import SwiftUI

struct UsageReasonPrompt: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        PlateView(symbol: "sparkles", symbolColor: Brand.waterLight,
                  title: UsageReasonText.question, message: UsageReasonText.plateMessage,
                  actionTitle: nil, onAction: {},
                  onDismiss: { manager.markUsageReasonAsked() },
                  dismissTitle: UsageReasonText.later) {
            VStack(spacing: 8) {
                ForEach(UsageReason.allCases, id: \.self) { reason in
                    Button { manager.setUsageReason(reason) } label: { row(reason) }
                        .buttonStyle(PressableStyle())
                }
            }
            .padding(.trailing, 6)
        }
    }

    /// Même rangée que l'accueil : texte blanc, fond discret et filet, sans
    /// le bleu d'accent du système ; même rayon que le bouton d'action.
    private func row(_ reason: UsageReason) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Text(verbatim: reason.label)
            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(shape.fill(Brand.inset))
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
    }
}
```

- [ ] **Step 6: Réécrire `SupportNudgeCard`** — remplacer tout `src/HydroBar/HydroBariOS/SupportNudgeCard.swift` par :

```swift
//
//  SupportNudgeCard.swift
//  HydroBariOS
//
//  La mention unique du pack Soutien sur Aujourd'hui, après 7 jours réguliers
//  (spec pack-soutien § 6), au format commun des plaques (spec Accueil « Et
//  aussi » § 7 a) : titre, phrase, « Découvrir » et ✕. « Découvrir », ✕ ou le
//  balayage l'écartent pour de bon (l'hôte écrit `supportNudgeShown`).
//

import SwiftUI

struct SupportNudgeCard: View {
    let onDiscover: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        PlateView(symbol: "heart.fill", symbolColor: Brand.waterLight,
                  title: String(localized: "7 days with HydroBar",
                                comment: "Today plate title: shown once after 7 regular days, invites to support the app"),
                  message: String(localized: "HydroBar is free: if it helps you, you can support it.",
                                  comment: "Today plate message under “7 days with HydroBar”"),
                  actionTitle: String(localized: "Discover",
                                      comment: "Support card button: opens the support page in Settings"),
                  onAction: onDiscover, onDismiss: onDismiss)
    }
}
```

- [ ] **Step 7: Mettre à jour le catalogue** — ajouter les trois clés :

```bash
mkdir -p build/strings
cat > build/strings/plates.json <<'EOF'
[
  {"key": "One tap is enough. You can change it later in Settings.",
   "comment": "Today plate: under “What brings you here?”, above the five reasons",
   "de": "Ein Tippen genügt. Du kannst es später in den Einstellungen ändern.",
   "es": "Basta un toque. Puedes cambiarlo después en Ajustes.",
   "fr": "Un toucher suffit. Vous pourrez changer d'avis dans Réglages.",
   "it": "Basta un tocco. Puoi cambiarlo più tardi nelle Impostazioni.",
   "ja": "タップするだけ。あとから設定で変更できます。",
   "nl": "Eén tik is genoeg. Je kunt het later wijzigen in Instellingen.",
   "pt": "Basta um toque. Você pode mudar depois nos Ajustes.",
   "zh-Hans": "轻点一下即可。之后可以在设置中更改。"},
  {"key": "7 days with HydroBar",
   "comment": "Today plate title: shown once after 7 regular days, invites to support the app",
   "de": "7 Tage mit HydroBar", "es": "7 días con HydroBar", "fr": "7 jours avec HydroBar",
   "it": "7 giorni con HydroBar", "ja": "HydroBarと7日間", "nl": "7 dagen met HydroBar",
   "pt": "7 dias com o HydroBar", "zh-Hans": "与 HydroBar 相伴 7 天"},
  {"key": "HydroBar is free: if it helps you, you can support it.",
   "comment": "Today plate message under “7 days with HydroBar”",
   "de": "HydroBar ist kostenlos: Wenn es dir hilft, kannst du es unterstützen.",
   "es": "HydroBar es gratis: si te ayuda, puedes apoyarlo.",
   "fr": "HydroBar est gratuit : si l'app vous aide, vous pouvez la soutenir.",
   "it": "HydroBar è gratuito: se ti aiuta, puoi sostenerlo.",
   "ja": "HydroBarは無料です。役に立っていたら、応援してもらえるとうれしいです。",
   "nl": "HydroBar is gratis: als de app je helpt, kun je hem steunen.",
   "pt": "O HydroBar é gratuito: se ele ajuda, você pode apoiá-lo.",
   "zh-Hans": "HydroBar 是免费的：如果它对你有帮助，欢迎支持。"}
]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/plates.json
```

Puis retirer les deux clés devenues inutiles (même format d'écriture que le script) :

```bash
python3 -I - src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
import json, re, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    catalog = json.load(f)
for key in ["You've been drinking regularly for 7 days. HydroBar is free: if it helps you, you can support it.",
            "No thanks"]:
    catalog["strings"].pop(key, None)
text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
print("✓ 2 clés retirées")
EOF
git diff --stat src/HydroBar/HydroBarShared/Localizable.xcstrings
```

Expected: `✓ 3 clé(s)`, `✓ 2 clés retirées`, et le diff ne touche que ces cinq entrées.

- [ ] **Step 8: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/LocalizationCatalogTests`, puis IOS, puis `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarUI/UsageReasonText.swift src/HydroBar/HydroBarTests/LocalizationCatalogTests.swift`
Expected: `TEST SUCCEEDED`, `BUILD SUCCEEDED`, aucune sortie de swiftlint.

- [ ] **Step 9: Contrôle visuel** — SIM, puis :

```bash
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBResetUsageReason YES -hasCompletedOnboarding YES -HBTodayAnchor reason && sleep 5
xcrun simctl io $DEV screenshot build/shot-plate-reason.png
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBSupportNudge YES -usageReasonAsked YES -HBTodayAnchor support && sleep 5
xcrun simctl io $DEV screenshot build/shot-plate-support.png
```

Expected (lire les captures) : plaque « Qu'est-ce qui vous amène ? » avec icône, phrase, ✕ et cinq choix pleine largeur, sans bouton bleu ; plaque « 7 jours avec HydroBar » avec phrase, « Découvrir » et ✕. Toutes deux au style de carte courant.

- [ ] **Step 10: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `TEST SUCCEEDED`, `failedTests : 0`, `passedTests` = base + 4.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBariOS/PlateView.swift src/HydroBar/HydroBariOS/UsageReasonPrompt.swift \
  src/HydroBar/HydroBariOS/SupportNudgeCard.swift src/HydroBar/HydroBarUI/UsageReasonText.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarTests/LocalizationCatalogTests.swift
git commit -m "$(cat <<'EOF'
Plaques : « Pourquoi » et Soutien au format commun (PlateView)

Icône, titre, phrase, ✕ et balayage pour écarter ; les cinq raisons tiennent
lieu de bouton d'action, ✕ vaut « Plus tard ». Soutien : « 7 jours avec
HydroBar », phrase et « Découvrir ». Ordre et logique d'affichage inchangés.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 2: Série synchronisée — pauses et jalons fêtés (correctif b)

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SyncedSettings.swift` (types `.stringArray`/`.data`, 2 clés, `unionKeys`, `union`)
- Modify: `src/HydroBar/HydroBarCore/SyncMerge.swift:93-117` (branche union dans `mergeSetting`)
- Modify: `src/HydroBar/HydroBarCore/MilestoneTracker.swift:5-6` (commentaire)
- Modify: `src/HydroBar/HydroBarCore/StreakPause.swift:122` (commentaire)
- Modify: `src/HydroBar/HydroBarTests/SanteSyncTests.swift:31-43`, `src/HydroBar/HydroBarTests/SyncedSettingsTests.swift:25`
- Create: `src/HydroBar/HydroBarTests/StreakSyncTests.swift`

**Interfaces:**
- Consumes: `StreakPauseStore.key` (`"streakPauses"`, JSON en `Data`), `MilestoneTracker.celebratedKey` (`"celebratedMilestones"`, `[String]` trié), `MilestoneTracker.seededKey`, `SyncMerge.apply(_:to:settingKeys:localSetting:)`, `SyncMapper.settingRecord(key:json:modifiedAt:)`.
- Produces:
  - `SyncedSettings.ValueType.stringArray`, `.data` ; registre à 28 clés ; `directKeys` contient `"streakPauses"` et `"celebratedMilestones"`.
  - `SyncedSettings.unionKeys: Set<String>` (= `[MilestoneTracker.celebratedKey]`) et `SyncedSettings.union(_ local: String, _ remote: String, forKey: String) -> String?` (JSON de l'union triée, `nil` hors `unionKeys`).
  - Règle de fusion : `celebratedMilestones` par union (tampon = le plus récent des deux, la nôtre repart si l'autre n'a pas tout) ; `streakPauses` garde « le plus récent gagne ». `milestonesSeeded` reste local.
- Pourquoi « le plus récent gagne » pour les pauses : `StreakPauses.resume` efface une pause à venir ou raccourcit la pause en cours, et `archivingLeave` crée sous un nouvel UUID, sur chaque appareil, la pause des congés terminés ; une union ressusciterait la pause effacée, rallongerait la pause raccourcie (même `id`, deux versions) et doublerait les congés archivés. Une pause est un geste rare et volontaire : le dernier geste fait foi.

- [ ] **Step 1: Écrire les tests (RED)** — créer `src/HydroBar/HydroBarTests/StreakSyncTests.swift` :

```swift
//
//  StreakSyncTests.swift
//  HydroBarTests
//
//  La série calme synchronisée en entier (spec Accueil « Et aussi » § 7 b) :
//  les pauses (le plus récent gagne) et les jalons fêtés (union).
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let celebrated = MilestoneTracker.celebratedKey

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.streakSync.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

/// Un lot d'une seule fiche de réglage, contre une valeur locale.
private func merge(_ key: String, local: String, at localDate: Date,
                   remote: String, at remoteDate: Date) -> SyncMerge.Outcome {
    SyncMerge.apply([SyncMapper.settingRecord(key: key, json: remote, modifiedAt: remoteDate)],
                    to: IntakeLog(), settingKeys: SyncedSettings.keys,
                    localSetting: { $0 == key ? (local, localDate) : nil })
}

/// Le JSON que l'appareil enverrait pour ces pauses.
private func pausesJSON(_ pauses: [StreakPause]) -> String {
    let defaults = freshDefaults()
    StreakPauseStore(defaults: defaults).save(pauses)
    return SyncedSettings.json(forKey: StreakPauseStore.key, in: defaults) ?? ""
}

@Suite struct StreakSyncTests {
    @Test func pausesAndCelebratedMilestonesJoinTheRegistry() {
        #expect(SyncedSettings.registry[StreakPauseStore.key] == .data)
        #expect(SyncedSettings.registry[celebrated] == .stringArray)
        #expect(SyncedSettings.registry[MilestoneTracker.seededKey] == nil)
        #expect(SyncedSettings.directKeys.isSuperset(of: [StreakPauseStore.key, celebrated]))
        #expect(SyncedSettings.unionKeys == [celebrated])
    }

    @Test func storedValuesRoundTripThroughJSON() throws {
        let source = freshDefaults()
        let pause = StreakPause(id: UUID(), startDay: "2026-12-01", endDay: "2026-12-03", reason: .sick)
        StreakPauseStore(defaults: source).save([pause])
        source.set(["days7", "firstRing"], forKey: celebrated)
        let target = freshDefaults()
        for key in [StreakPauseStore.key, celebrated] {
            let json = try #require(SyncedSettings.json(forKey: key, in: source))
            #expect(SyncedSettings.isValid(json: json, forKey: key))
            #expect(SyncedSettings.write(json: json, forKey: key, to: target))
        }
        #expect(StreakPauseStore(defaults: target).load() == [pause])
        #expect(target.stringArray(forKey: celebrated) == ["days7", "firstRing"])
        #expect(!SyncedSettings.isValid(json: "\"days7\"", forKey: celebrated))
    }

    @Test func disjointCelebrationsAreUnitedAndSentBack() {
        let outcome = merge(celebrated, local: "[\"firstRing\"]", at: t0, remote: "[\"days7\"]", at: t0.addingTimeInterval(5))
        #expect(outcome.settings == [SyncMerge.SettingUpdate(key: celebrated, json: "[\"days7\",\"firstRing\"]",
                                                              modifiedAt: t0.addingTimeInterval(5))])
        #expect(outcome.staleRemote == [.setting(celebrated)])
    }

    @Test func anOlderRemoteStillAddsItsCelebrations() {
        let outcome = merge(celebrated, local: "[\"days7\"]", at: t0,
                            remote: "[\"days7\",\"firstRing\"]", at: t0.addingTimeInterval(-60))
        #expect(outcome.settings == [SyncMerge.SettingUpdate(key: celebrated, json: "[\"days7\",\"firstRing\"]",
                                                              modifiedAt: t0)])
        #expect(outcome.staleRemote.isEmpty)
    }

    @Test func aNewerRemoteNeverRemovesACelebration() {
        let outcome = merge(celebrated, local: "[\"days7\",\"firstRing\"]", at: t0,
                            remote: "[\"days7\"]", at: t0.addingTimeInterval(60))
        #expect(outcome.settings.isEmpty)
        #expect(outcome.staleRemote == [.setting(celebrated)])
    }

    @Test func twoDevicesEndWithTheSameCelebrations() {
        let mac = "[\"days30\"]"
        let phone = "[\"days7\",\"firstRing\"]"
        let onMac = merge(celebrated, local: mac, at: t0, remote: phone, at: t0.addingTimeInterval(1)).settings.first?.json
        let onPhone = merge(celebrated, local: phone, at: t0.addingTimeInterval(1), remote: mac, at: t0).settings.first?.json
        #expect(onMac == "[\"days30\",\"days7\",\"firstRing\"]")
        #expect(onMac == onPhone)
    }

    /// « Reprendre » raccourcit une pause : la version la plus récente gagne,
    /// une union rallongerait la pause.
    @Test func pausesFollowTheLatestWriter() {
        let id = UUID()
        let declared = pausesJSON([StreakPause(id: id, startDay: "2026-12-01", endDay: "2026-12-10", reason: .travel)])
        let resumed = pausesJSON([StreakPause(id: id, startDay: "2026-12-01", endDay: "2026-12-04", reason: .travel)])
        #expect(!SyncedSettings.unionKeys.contains(StreakPauseStore.key))
        let newer = merge(StreakPauseStore.key, local: declared, at: t0, remote: resumed, at: t0.addingTimeInterval(60))
        #expect(newer.settings.map(\.json) == [resumed])
        #expect(newer.staleRemote.isEmpty)
        let older = merge(StreakPauseStore.key, local: resumed, at: t0, remote: declared, at: t0.addingTimeInterval(-60))
        #expect(older.settings.isEmpty)
        #expect(older.staleRemote == [.setting(StreakPauseStore.key)])
    }

    /// Un jalon fêté sur l'autre appareil ne se rejoue pas ici.
    @Test func aReceivedCelebrationClearsThePendingMilestone() {
        let defaults = freshDefaults()
        let tracker = MilestoneTracker(defaults: defaults)
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == .firstRing)
        #expect(SyncedSettings.write(json: "[\"days7\",\"firstRing\"]", forKey: celebrated, to: defaults))
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == nil)
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/StreakSyncTests`
Expected: `TEST FAILED` à la compilation (`type 'SyncedSettings.ValueType' has no member 'data'`, `unionKeys` inconnu).

- [ ] **Step 3: Étendre le registre** — dans `src/HydroBar/HydroBarCore/SyncedSettings.swift` :

Remplacer l'énumération des types :

```swift
    enum ValueType {
        case double, int, bool, string
        /// Liste de chaînes (`stringArray(forKey:)`) : les jalons fêtés.
        case stringArray
        /// Données (`data(forKey:)`), en base64 dans le JSON : les pauses de la série.
        case data
    }
```

Remplacer le commentaire du registre par :

```swift
    /// Les 28 réglages partagés par l'iPhone et le Mac (spec § 6.2, spec
    /// Santé pour six d'entre eux, la série calme et la raison d'usage depuis
    /// la fusion, puis les pauses et les jalons fêtés, spec Accueil « Et
    /// aussi » § 7 b). Rien de ce qui vient de Santé ou de la météo n'y entre
    /// (`DeviceOnlyKeys`).
```

Après l'entrée `"usageReason": .string,` ajouter :

```swift
        // Série calme, suite (spec Accueil « Et aussi » § 7 b) : les pauses
        // (le plus récent gagne : « Reprendre » efface ou raccourcit) et les
        // jalons fêtés (union, `unionKeys`). « Amorcé » reste local.
        "streakPauses": .data,
        "celebratedMilestones": .stringArray,
```

Remplacer `directKeys` par :

```swift
    static let directKeys: Set<String> = [
        "goalBonus", "programWake", "programBedtime", "programBedtimeLeadMinutes", "challengeActive", "challengeHistory",
        "usageReason", "streakPauses", "celebratedMilestones",
    ]

    /// Réglages fusionnés par union plutôt que « le plus récent gagne » : des
    /// listes où rien ne se retire (un jalon fêté le reste). `SyncMerge` les
    /// unit quel que soit le tampon.
    static let unionKeys: Set<String> = [MilestoneTracker.celebratedKey]
```

Dans `json(forKey:in:)`, après `case .string: …` :

```swift
        case .stringArray: data = (object as? [String]).flatMap { try? encoder.encode($0) }
        case .data: data = (object as? Data).flatMap { try? encoder.encode($0) }
```

Dans `decodedValue(json:forKey:)`, après `case .string: …` :

```swift
        case .stringArray:
            return try? decoder.decode([String].self, from: data)
        case .data:
            return try? decoder.decode(Data.self, from: data)
```

Après `isValid(json:forKey:)` ajouter :

```swift
    /// L'union triée de deux listes, en JSON ; `nil` si `key` ne se fusionne
    /// pas par union ou si l'un des JSON n'est pas une liste.
    static func union(_ local: String, _ remote: String, forKey key: String) -> String? {
        guard unionKeys.contains(key),
              let mine = decodedValue(json: local, forKey: key) as? [String],
              let theirs = decodedValue(json: remote, forKey: key) as? [String],
              let data = try? JSONEncoder().encode(Set(mine).union(theirs).sorted())
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
```

- [ ] **Step 4: Fusion par union** — dans `src/HydroBar/HydroBarCore/SyncMerge.swift`, remplacer le commentaire et le corps de `mergeSetting` par :

```swift
    /// Le plus récent gagne ; à égalité de tampon, le JSON le plus grand. Une
    /// valeur qui ne correspond pas au type du registre perd toujours : elle
    /// ne s'écrirait pas, et les appareils divergeraient pour de bon. La
    /// valeur locale, s'il y en a une, repart alors pour la remplacer.
    /// Exception, `SyncedSettings.unionKeys` (jalons fêtés) : l'union des deux,
    /// datée du plus récent ; la nôtre repart si l'autre appareil n'a pas tout.
    private static func mergeSetting(_ remote: SettingUpdate, local: (json: String, modifiedAt: Date)?,
                                     into outcome: inout Outcome) {
        let ref = SyncRecordRef.setting(remote.key)
        let isValid = SyncedSettings.isValid(json: remote.json, forKey: remote.key)
        // Jamais écrit ici : la valeur reçue est prise si elle s'écrit, et il
        // n'y a rien à renvoyer.
        guard let local else {
            if isValid { take(remote, into: &outcome) }
            markStale(ref, false, in: &outcome)
            return
        }
        guard local.json != remote.json else {
            markStale(ref, false, in: &outcome)
            return
        }
        if isValid, let merged = SyncedSettings.union(local.json, remote.json, forKey: remote.key) {
            if merged != local.json {
                take(SettingUpdate(key: remote.key, json: merged, modifiedAt: max(local.modifiedAt, remote.modifiedAt)),
                     into: &outcome)
            }
            markStale(ref, merged != remote.json, in: &outcome)
            return
        }
        let remoteWins = isValid && (remote.modifiedAt != local.modifiedAt
            ? remote.modifiedAt > local.modifiedAt
            : remote.json > local.json)
        if remoteWins { take(remote, into: &outcome) }
        markStale(ref, !remoteWins, in: &outcome)
    }
```

(Le coordinateur applique les prises avant de renvoyer les fiches périmées : la fiche renvoyée porte l'union, lue dans UserDefaults avec son tampon.)

- [ ] **Step 5: Commentaires** — dans `src/HydroBar/HydroBarCore/MilestoneTracker.swift`, remplacer les lignes 5-6 :

```swift
//  Quel jalon reste à célébrer sur cet appareil. « Célébré » se synchronise
//  par union (`SyncedSettings.unionKeys`) : un médaillon fêté sur un appareil
//  ne se rejoue pas sur l'autre. « Amorcé » (`seededKey`) reste local.
```

Dans `src/HydroBar/HydroBarCore/StreakPause.swift`, au-dessus de `struct StreakPauseStore {` :

```swift
/// Synchronisé (`SyncedSettings`, le plus récent gagne) : « Reprendre » efface
/// ou raccourcit une pause, ce qu'une union annulerait.
```

- [ ] **Step 6: Mettre à jour les tests existants**

Dans `src/HydroBar/HydroBarTests/SanteSyncTests.swift` :

```swift
    // `usageReason` (raison d'usage), les pauses et les jalons fêtés sont lus directement eux aussi.
    #expect(SyncedSettings.directKeys == Set(added.keys).union(["usageReason", StreakPauseStore.key,
                                                                MilestoneTracker.celebratedKey]))
    #expect(SyncedSettings.keys.count == 28)
```

et `streakAndUsageReasonJoinTheSyncedSettings` devient :

```swift
@Test func streakAndUsageReasonJoinTheSyncedSettings() {
    // Fusion de la série calme et de la raison d'usage : la série, ses pauses,
    // ses jalons fêtés et la raison suivent l'utilisateur ; « déjà demandé »
    // et « amorcé » restent locaux.
    #expect(SyncedSettings.registry["showStreak"] == .bool)
    #expect(SyncedSettings.registry[UsageReasonStore.reasonKey] == .string)
    #expect(SyncedSettings.registry[UsageReasonStore.askedKey] == nil)
    #expect(SyncedSettings.registry[MilestoneTracker.seededKey] == nil)
    #expect(UsageReasonGate.key == UsageReasonStore.reasonKey)
    #expect(UsageReasonGate.medical == UsageReason.medical.rawValue)
}
```

Dans `src/HydroBar/HydroBarTests/SyncedSettingsTests.swift:25` : `#expect(SyncedSettings.keys.count == 28)`.

- [ ] **Step 7: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/StreakSyncTests`, puis TEST complet, COMPTE, GARDES, `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarCore/SyncedSettings.swift src/HydroBar/HydroBarCore/SyncMerge.swift src/HydroBar/HydroBarTests/StreakSyncTests.swift`
Expected: `TEST SUCCEEDED` ; `passedTests` = base + 12 (4 de la tâche 1 + 8) ; `everySyncedSettingIsReloadedByTheManager` (SyncReceptionTests) passe sans changement ; gardes OK ; aucune sortie de swiftlint.

- [ ] **Step 8: Commit**

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarCore/SyncedSettings.swift src/HydroBar/HydroBarCore/SyncMerge.swift \
  src/HydroBar/HydroBarCore/MilestoneTracker.swift src/HydroBar/HydroBarCore/StreakPause.swift \
  src/HydroBar/HydroBarTests/StreakSyncTests.swift src/HydroBar/HydroBarTests/SanteSyncTests.swift \
  src/HydroBar/HydroBarTests/SyncedSettingsTests.swift
git commit -m "$(cat <<'EOF'
Synchro : pauses de la série et jalons fêtés suivent l'utilisateur

Deux réglages de plus (fiches .setting, sans schéma CloudKit). Les jalons
fêtés s'unissent : un médaillon fêté sur un appareil ne se rejoue pas sur
l'autre. Les pauses gardent « le plus récent gagne » : « Reprendre » efface
ou raccourcit, ce qu'une union annulerait. « Amorcé » reste local.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 3: Double tape du défi après le médaillon (correctif c)

**Files:**
- Create: `src/HydroBar/HydroBarCore/ChallengeHapticQueue.swift`
- Create: `src/HydroBar/HydroBariOS/ChallengeDayHaptic.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (retire `challengeDoneToday`, `noteChallengeDay()` et sa tâche ; ajoute le modificateur)
- Test: `src/HydroBar/HydroBarTests/ChallengeHapticQueueTests.swift`

**Interfaces:**
- Consumes: `Challenge.isTodayDone(_:)`, `manager.challengeProgress()`, `manager.currentMl`, `manager.showStreak`, `MilestoneTracker.pending`, `HapticPatterns.challengeDay`, `HapticsService.shared`.
- Produces:
  - `struct ChallengeHapticQueue: Equatable` : `static let afterPour: TimeInterval = 1.1`, `static let afterMilestone: TimeInterval = 0.6`, `private(set) var isOwed: Bool`, `mutating func challengeDayReached(milestoneActive: Bool) -> TimeInterval?`, `mutating func milestoneChanged(active: Bool) -> TimeInterval?`, `mutating func shouldPlay(milestoneActive: Bool) -> Bool`.
  - `struct ChallengeDayHaptic: ViewModifier` (`manager`, `milestones`, `isHidden`).
- Un médaillon est « actif » quand `manager.showStreak && milestones.pending != nil` : `MilestonePresenter` l'ouvre 1,2 s après et `pending` ne change qu'à sa fermeture (`markCelebrated`). C'est vrai dès la prise qui débloque le jalon, donc avant l'ouverture : la double tape ne part jamais dans l'intervalle.

- [ ] **Step 1: Écrire les tests (RED)** — `src/HydroBar/HydroBarTests/ChallengeHapticQueueTests.swift` :

```swift
//
//  ChallengeHapticQueueTests.swift
//  HydroBarTests
//
//  La double tape du jour de défi attend la fermeture du médaillon (spec
//  Accueil « Et aussi » § 7 c).
//

import Testing
@testable import HydroBar

@Suite struct ChallengeHapticQueueTests {
    @Test func withoutMilestoneItPlaysAfterThePour() {
        var queue = ChallengeHapticQueue()
        #expect(queue.challengeDayReached(milestoneActive: false) == ChallengeHapticQueue.afterPour)
        #expect(!queue.isOwed)
        #expect(queue.milestoneChanged(active: false) == nil)
    }

    @Test func itWaitsForTheMedallionToClose() {
        var queue = ChallengeHapticQueue()
        #expect(queue.challengeDayReached(milestoneActive: true) == nil)
        #expect(queue.isOwed)
        // Le médaillon s'ouvre, puis un second jalon le remplace : toujours dû.
        #expect(queue.milestoneChanged(active: true) == nil)
        #expect(queue.isOwed)
        #expect(queue.milestoneChanged(active: false) == ChallengeHapticQueue.afterMilestone)
        #expect(!queue.isOwed)
        // Une seule fois.
        #expect(queue.milestoneChanged(active: false) == nil)
    }

    @Test func aMedallionArrivingBeforeThePlayTakesOver() {
        var queue = ChallengeHapticQueue()
        #expect(queue.challengeDayReached(milestoneActive: false) == ChallengeHapticQueue.afterPour)
        #expect(!queue.shouldPlay(milestoneActive: true))
        #expect(queue.isOwed)
        #expect(queue.milestoneChanged(active: false) == ChallengeHapticQueue.afterMilestone)
        #expect(queue.shouldPlay(milestoneActive: false))
    }

    @Test func theMedallionPauseIsShorterThanThePour() {
        #expect(ChallengeHapticQueue.afterMilestone < ChallengeHapticQueue.afterPour)
        #expect(ChallengeHapticQueue.afterPour == 1.1)
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/ChallengeHapticQueueTests`
Expected: `TEST FAILED` (`cannot find 'ChallengeHapticQueue' in scope`).

- [ ] **Step 3: La file (Core)** — `src/HydroBar/HydroBarCore/ChallengeHapticQueue.swift` :

```swift
//
//  ChallengeHapticQueue.swift
//  HydroBar
//
//  La double tape du jour de défi réussi ne tombe plus sur le médaillon de
//  jalon (spec Accueil « Et aussi » § 7 c) : si un médaillon attend ou est à
//  l'écran, elle attend sa fermeture, puis joue un court instant après. Pur :
//  la vue dit quand le jour est réussi et quand le médaillon change, la file
//  répond par un délai ou par rien.
//

import Foundation

struct ChallengeHapticQueue: Equatable {
    /// Après le versement haptique de la prise qui valide le jour.
    static let afterPour: TimeInterval = 1.1
    /// Après la fermeture du médaillon.
    static let afterMilestone: TimeInterval = 0.6

    /// Une double tape attend la fermeture du médaillon.
    private(set) var isOwed = false

    /// Le jour du défi vient d'être réussi.
    /// - Returns: le délai avant de jouer, ou `nil` si elle attend le médaillon.
    mutating func challengeDayReached(milestoneActive: Bool) -> TimeInterval? {
        guard !milestoneActive else {
            isOwed = true
            return nil
        }
        return Self.afterPour
    }

    /// Un médaillon s'annonce ou se ferme.
    /// - Returns: le délai avant de jouer la double tape due, ou `nil`.
    mutating func milestoneChanged(active: Bool) -> TimeInterval? {
        guard isOwed, !active else { return nil }
        isOwed = false
        return Self.afterMilestone
    }

    /// Au moment de jouer : un médaillon arrivé entre-temps reprend la main.
    /// - Returns: `true` s'il faut jouer maintenant.
    mutating func shouldPlay(milestoneActive: Bool) -> Bool {
        guard !milestoneActive else {
            isOwed = true
            return false
        }
        return true
    }
}
```

- [ ] **Step 4: Le modificateur (iPhone)** — `src/HydroBar/HydroBariOS/ChallengeDayHaptic.swift` :

```swift
//
//  ChallengeDayHaptic.swift
//  HydroBariOS
//
//  La double tape du jour de défi réussi, jouée au passage pendant que
//  l'écran est visible, après le versement, et jamais sur le médaillon de
//  jalon (`ChallengeHapticQueue`, spec Accueil « Et aussi » § 7 c). Sorti de
//  TodayView pour la limite de longueur du lint.
//

import SwiftUI

struct ChallengeDayHaptic: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @ObservedObject var milestones: MilestoneTracker
    let isHidden: Bool

    /// Le jour du défi était déjà réussi : la double tape ne se joue qu'au passage.
    @State private var doneToday = false
    @State private var queue = ChallengeHapticQueue()

    /// Un médaillon attend ou est à l'écran : `MilestonePresenter` le montre
    /// tant que `pending` n'est pas fêté, série affichée.
    private var milestoneActive: Bool { manager.showStreak && milestones.pending != nil }

    func body(content: Content) -> some View {
        content
            .task { doneToday = Challenge.isTodayDone(manager.challengeProgress()) }
            .onChange(of: manager.currentMl) { noteChallengeDay() }
            .onChange(of: milestoneActive) { _, active in
                if let delay = queue.milestoneChanged(active: active) { play(after: delay) }
            }
    }

    private func noteChallengeDay() {
        let done = Challenge.isTodayDone(manager.challengeProgress())
        defer { doneToday = done }
        guard done, !doneToday, !isHidden else { return }
        if let delay = queue.challengeDayReached(milestoneActive: milestoneActive) { play(after: delay) }
    }

    private func play(after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard queue.shouldPlay(milestoneActive: milestoneActive) else { return }
            HapticsService.shared.play(HapticPatterns.challengeDay)
        }
    }
}
```

- [ ] **Step 5: Brancher dans `TodayView`** — dans `src/HydroBar/HydroBariOS/TodayView.swift` :

Supprimer :

```swift
    /// Le jour du défi était déjà réussi : la double tape ne se joue qu'au passage.
    @State private var challengeDoneToday = false
```

Remplacer :

```swift
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
            noteChallengeDay()
        }
```

par :

```swift
        // La double tape du défi, après le médaillon s'il y en a un.
        .modifier(ChallengeDayHaptic(manager: manager, milestones: milestones, isHidden: isHidden))
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
        }
```

Supprimer la ligne `.task { challengeDoneToday = Challenge.isTodayDone(manager.challengeProgress()) }`, puis la fonction entière avec son commentaire :

```swift
    /// Le jour du défi vient d'être réussi pendant que l'écran est visible :
    /// la double tape, après le versement.
    private func noteChallengeDay() {
        let done = Challenge.isTodayDone(manager.challengeProgress())
        defer { challengeDoneToday = done }
        guard done, !challengeDoneToday, !isHidden else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            HapticsService.shared.play(HapticPatterns.challengeDay)
        }
    }
```

Vérifier : `grep -n "challengeDoneToday\|noteChallengeDay" src/HydroBar/HydroBariOS/TodayView.swift` ne rend rien ; `wc -l src/HydroBar/HydroBariOS/TodayView.swift` rend environ 573.

- [ ] **Step 6: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/ChallengeHapticQueueTests`, IOS, GARDES, `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarCore/ChallengeHapticQueue.swift src/HydroBar/HydroBarTests/ChallengeHapticQueueTests.swift`
Expected: `TEST SUCCEEDED`, `BUILD SUCCEEDED`, gardes OK, swiftlint muet.

- [ ] **Step 7: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `passedTests` = base + 16, `failedTests : 0`.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarCore/ChallengeHapticQueue.swift src/HydroBar/HydroBariOS/ChallengeDayHaptic.swift \
  src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBarTests/ChallengeHapticQueueTests.swift
git commit -m "$(cat <<'EOF'
Haptique : la double tape du défi attend la fermeture du médaillon

File pure dans Core (ChallengeHapticQueue, testée) : sans médaillon, 1,1 s
après le versement comme avant ; avec un médaillon en attente ou à l'écran,
0,6 s après sa fermeture. Sorti de TodayView dans un modificateur.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 4: Core et textes de la page « Et aussi » (étapes, lien App Store, phrases Siri traduites)

**Files:**
- Create: `src/HydroBar/HydroBarCore/OnboardingStep.swift`
- Create: `src/HydroBar/HydroBarCore/AlsoPage.swift` (`AppLinks`, `AlsoPage`)
- Create: `src/HydroBar/HydroBarUI/AlsoPageText.swift`
- Create: `src/HydroBar/HydroBarIntents/AppShortcuts.xcstrings`
- Modify: `src/HydroBar/HydroBar/SupportSettingsPage.swift:113` (lien via `AppLinks.appStore`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (19 clés)
- Test: `src/HydroBar/HydroBarTests/AlsoPageTests.swift`

**Interfaces:**
- Consumes: `SyncState` (Core), `ChallengeID.noSoda`, `ChallengeText.name(_:)` (HydroBarUI), `SourceCatalog` (tâche 1).
- Produces:
  - `enum OnboardingStep: Int, CaseIterable { case reason, goal, presets, reminders, also }` ; `static var count: Int` ; `var isLast: Bool` ; `static func debugIndex(requested: Int) -> Int?` (1…count → 0…count-1).
  - `enum AppLinks { static let appStore: URL }` = `https://apps.apple.com/app/id6822246305`.
  - `enum AlsoPage` : `enum Platform { case iPhone, mac }`, `enum SyncNote: Equatable { case synced, signIn, hidden }`, `static func syncNote(for: SyncState) -> SyncNote`, `static let featuredChallenge: ChallengeID` (= `.noSoda`).
  - `enum AlsoPageText` (HydroBarUI) : `title`, `subtitle`, `challengesTitle`, `challengesBody`, `challengesMacHint`, `seeChallenges`, `everywhereTitle`, `everywherePhone`, `everywhereMac`, `siriAddWater`, `otherDeviceTitle`, `alsoOnMac`, `alsoOnIPhone`, `syncs`, `signInPhone`, `signInMac`, `sendLink`, `openInAppStore`, `scanWithIPhone`, `free` (tous `String`), `static func joined(_ parts: [String]) -> String`, `static func otherDeviceBody(platform: AlsoPage.Platform, note: AlsoPage.SyncNote) -> String`.

- [ ] **Step 1: Écrire les tests (RED)** — `src/HydroBar/HydroBarTests/AlsoPageTests.swift` :

```swift
//
//  AlsoPageTests.swift
//  HydroBarTests
//
//  La page « Et aussi » de l'accueil (spec 2026-12-21 § 2) : étapes, lien
//  App Store, texte de « L'autre appareil » selon la synchro, chaînes et
//  phrase Siri traduites. Aucun texte attendu dans la langue de l'hôte.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AlsoPageTests {
    static let keys = [
        "And Also", "Three things to know, nothing to set.",
        "One-week challenges, at your own pace. For example: “%@”.", "In Settings, Hydration page.",
        "See Challenges", "Everywhere", "Add a glass from the widget, Control Center or Siri: “%@”.",
        "Add a glass with a keyboard shortcut, the desktop widget, the Shortcuts app or Siri.",
        "Add water in HydroBar", "The Other Device", "HydroBar is also on Mac, in the menu bar.",
        "HydroBar is also on iPhone.", "Everything syncs through iCloud, no account needed.",
        "Sign in to iCloud in Settings to sync.", "Sign in to iCloud in System Settings to sync.",
        "Send the Link", "Open in the App Store", "Scan with your iPhone", "Free, no subscription.",
    ]
    static let shortcutPhrases = [
        "Log a drink in ${applicationName}", "Add water in ${applicationName}",
        "How much have I drunk in ${applicationName}", "${applicationName} status",
        "Undo last drink in ${applicationName}",
    ]

    @Test func onboardingHasFiveStepsEndingWithAlso() {
        #expect(OnboardingStep.count == 5)
        #expect(OnboardingStep.allCases.last == .also)
        #expect(OnboardingStep.reminders.rawValue == 3)
        #expect(!OnboardingStep.reminders.isLast)
        #expect(OnboardingStep.also.isLast)
    }

    @Test func debugStepAcceptsOneToFive() {
        #expect(OnboardingStep.debugIndex(requested: 1) == 0)
        #expect(OnboardingStep.debugIndex(requested: 5) == 4)
        #expect(OnboardingStep.debugIndex(requested: 0) == nil)
        #expect(OnboardingStep.debugIndex(requested: 6) == nil)
    }

    @Test func appStoreLinkIsTheUniversalListing() {
        #expect(AppLinks.appStore.absoluteString == "https://apps.apple.com/app/id6822246305")
    }

    @Test func syncNoteFollowsTheSyncState() {
        #expect(AlsoPage.syncNote(for: .disabled) == .hidden)
        #expect(AlsoPage.syncNote(for: .noAccount) == .signIn)
        for state in [SyncState.syncing, .upToDate(lastSync: nil), .quotaFull, .error, .accountChanged] {
            #expect(AlsoPage.syncNote(for: state) == .synced)
        }
        #expect(AlsoPage.featuredChallenge == .noSoda)
    }

    @Test func otherDeviceBodyAddsOrDropsTheSyncSentences() {
        let text = AlsoPageText.self
        #expect(text.otherDeviceBody(platform: .iPhone, note: .synced) == text.joined([text.alsoOnMac, text.syncs]))
        #expect(text.otherDeviceBody(platform: .iPhone, note: .signIn)
                == text.joined([text.alsoOnMac, text.syncs, text.signInPhone]))
        #expect(text.otherDeviceBody(platform: .iPhone, note: .hidden) == text.alsoOnMac)
        #expect(text.otherDeviceBody(platform: .mac, note: .signIn)
                == text.joined([text.alsoOnIPhone, text.syncs, text.signInMac]))
        #expect(text.otherDeviceBody(platform: .mac, note: .hidden) == text.alsoOnIPhone)
    }

    @Test func sentencesJoinWithoutASpaceAfterAnIdeographicFullStop() {
        #expect(AlsoPageText.joined(["One.", "Two."]) == "One. Two.")
        #expect(AlsoPageText.joined(["一。", "二。"]) == "一。二。")
        #expect(AlsoPageText.joined(["Alone."]) == "Alone.")
    }

    @Test func cardsCiteTheCatalogNotACopy() {
        #expect(AlsoPageText.challengesBody.contains(ChallengeText.name(.noSoda)))
        #expect(AlsoPageText.everywherePhone.contains(AlsoPageText.siriAddWater))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func alsoStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }

    /// La phrase citée est celle que Siri connaît, dans chaque langue (écart 4).
    @Test(.enabled(if: SourceCatalog.isReadable))
    func quotedSiriPhraseIsTheDeclaredAppShortcut() {
        let shortcuts = SourceCatalog.strings(SourceCatalog.appShortcuts)
        let localizable = SourceCatalog.strings(SourceCatalog.localizable)
        let intents = SourceCatalog.source("HydroBarIntents/HydroBarIntents.swift")
        for phrase in Self.shortcutPhrases {
            let declared = phrase.replacingOccurrences(of: "${applicationName}", with: "\\(.applicationName)")
            #expect(intents.contains("\"\(declared)\""), "\(phrase)")
            for language in SourceCatalog.languages {
                let value = SourceCatalog.value(shortcuts, key: phrase, language: language) ?? ""
                #expect(value.contains("${applicationName}"), "\(phrase) [\(language)]")
            }
        }
        for language in SourceCatalog.languages {
            let declared = SourceCatalog.value(shortcuts, key: "Add water in ${applicationName}", language: language)
            let quoted = SourceCatalog.value(localizable, key: "Add water in HydroBar", language: language)
            #expect(declared?.replacingOccurrences(of: "${applicationName}", with: "HydroBar") == quoted, "\(language)")
        }
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/AlsoPageTests`
Expected: `TEST FAILED` à la compilation (`cannot find 'OnboardingStep' in scope`).

- [ ] **Step 3: Étapes de l'accueil (Core)** — `src/HydroBar/HydroBarCore/OnboardingStep.swift` :

```swift
//
//  OnboardingStep.swift
//  HydroBar
//
//  Les cinq étapes de l'accueil, iPhone et Mac : pourquoi, objectif, touches,
//  rappels, et aussi (spec Accueil « Et aussi » § 2.1). L'index est celui de
//  l'état `step` d'OnboardingView.
//

import Foundation

enum OnboardingStep: Int, CaseIterable {
    case reason, goal, presets, reminders, also

    static var count: Int { allCases.count }

    var isLast: Bool { self == Self.allCases.last }

    /// `-HBOnboardingStep N` (1 à `count`) : l'index de l'étape, `nil` hors bornes.
    static func debugIndex(requested: Int) -> Int? {
        (1...count).contains(requested) ? requested - 1 : nil
    }
}
```

- [ ] **Step 4: Lien et règles de la page (Core)** — `src/HydroBar/HydroBarCore/AlsoPage.swift` :

```swift
//
//  AlsoPage.swift
//  HydroBar
//
//  La page « Et aussi » de l'accueil (spec 2026-12-21 § 2.2) : le lien App
//  Store, en un seul endroit, et ce que dit la carte « L'autre appareil »
//  selon l'état de la synchro. Les textes sont dans AlsoPageText (HydroBarUI).
//

import Foundation

enum AppLinks {
    /// La fiche App Store : achat universel, la même pour l'iPhone et le Mac.
    static let appStore = URL(string: "https://apps.apple.com/app/id6822246305")!
}

enum AlsoPage {
    enum Platform {
        case iPhone, mac
    }

    /// Ce que la carte « L'autre appareil » dit de la synchro.
    enum SyncNote: Equatable {
        /// « Tout se synchronise par iCloud, sans compte. »
        case synced
        /// La même phrase, plus « Connectez-vous à iCloud… ».
        case signIn
        /// Synchro coupée ou build sans iCloud : rien sur la synchro.
        case hidden
    }

    static func syncNote(for state: SyncState) -> SyncNote {
        switch state {
        case .disabled: .hidden
        case .noAccount: .signIn
        default: .synced
        }
    }

    /// Le défi cité en exemple, nommé par le catalogue (`ChallengeText`).
    static let featuredChallenge: ChallengeID = .noSoda
}
```

- [ ] **Step 5: Textes (HydroBarUI)** — `src/HydroBar/HydroBarUI/AlsoPageText.swift` :

```swift
//
//  AlsoPageText.swift
//  HydroBar
//
//  Les textes de la page « Et aussi » (spec 2026-12-21 § 2.2), communs à
//  l'iPhone et au Mac. Le défi cité vient du catalogue des défis, la phrase
//  Siri est celle déclarée dans AppShortcuts.xcstrings (un test les garde
//  identiques, langue par langue).
//

import Foundation

enum AlsoPageText {
    static var title: String {
        String(localized: "And Also", comment: "Onboarding: title of the last step (things to know, nothing to set)")
    }

    static var subtitle: String {
        String(localized: "Three things to know, nothing to set.", comment: "Onboarding: subtitle of the last step")
    }

    // MARK: Défis

    static var challengesTitle: String {
        String(localized: "Challenges", comment: "Settings section: calm challenges")
    }

    static var challengesBody: String {
        String(format: String(localized: "One-week challenges, at your own pace. For example: “%@”.",
                              comment: "Onboarding last step, Challenges card; %@ is a challenge name"),
               ChallengeText.name(AlsoPage.featuredChallenge))
    }

    static var challengesMacHint: String {
        String(localized: "In Settings, Hydration page.", comment: "Onboarding last step on Mac: where to find challenges")
    }

    static var seeChallenges: String {
        String(localized: "See Challenges", comment: "Button: closes the onboarding and opens the challenge list")
    }

    // MARK: Partout

    static var everywhereTitle: String {
        String(localized: "Everywhere", comment: "Onboarding last step: title of the quick add card")
    }

    static var everywherePhone: String {
        String(format: String(localized: "Add a glass from the widget, Control Center or Siri: “%@”.",
                              comment: "Onboarding last step on iPhone, quick add card; %@ is the Siri phrase"),
               siriAddWater)
    }

    static var everywhereMac: String {
        String(localized: "Add a glass with a keyboard shortcut, the desktop widget, the Shortcuts app or Siri.",
               comment: "Onboarding last step on Mac, quick add card")
    }

    /// La phrase « Add water in ${applicationName} » d'AppShortcuts.xcstrings, avec le nom de l'app.
    static var siriAddWater: String {
        String(localized: "Add water in HydroBar",
               comment: "Siri phrase quoted in the app; must match “Add water in ${applicationName}” in AppShortcuts.xcstrings")
    }

    // MARK: L'autre appareil

    static var otherDeviceTitle: String {
        String(localized: "The Other Device", comment: "Onboarding last step: title of the card about the other device")
    }

    static var alsoOnMac: String {
        String(localized: "HydroBar is also on Mac, in the menu bar.", comment: "Onboarding last step on iPhone: the Mac app")
    }

    static var alsoOnIPhone: String {
        String(localized: "HydroBar is also on iPhone.", comment: "Onboarding last step on Mac: the iPhone app")
    }

    static var syncs: String {
        String(localized: "Everything syncs through iCloud, no account needed.",
               comment: "Onboarding last step: iCloud sync, no HydroBar account")
    }

    static var signInPhone: String {
        String(localized: "Sign in to iCloud in Settings to sync.",
               comment: "Onboarding last step on iPhone, when no iCloud account")
    }

    static var signInMac: String {
        String(localized: "Sign in to iCloud in System Settings to sync.",
               comment: "Onboarding last step on Mac, when no iCloud account")
    }

    static var sendLink: String {
        String(localized: "Send the Link", comment: "Button: shares the App Store link")
    }

    static var openInAppStore: String {
        String(localized: "Open in the App Store", comment: "Button: opens the App Store page of HydroBar")
    }

    static var scanWithIPhone: String {
        String(localized: "Scan with your iPhone", comment: "Caption under the QR code of the App Store page (Mac)")
    }

    static var free: String {
        String(localized: "Free, no subscription.", comment: "Onboarding last step: footnote")
    }

    // MARK: Composition

    /// Des phrases à la suite : une espace entre elles, sauf après le point
    /// idéographique (japonais, chinois).
    static func joined(_ parts: [String]) -> String {
        parts.reduce("") { text, part in
            guard !text.isEmpty else { return part }
            return text.hasSuffix("。") ? text + part : text + " " + part
        }
    }

    static func otherDeviceBody(platform: AlsoPage.Platform, note: AlsoPage.SyncNote) -> String {
        var parts = [platform == .iPhone ? alsoOnMac : alsoOnIPhone]
        if note != .hidden { parts.append(syncs) }
        if note == .signIn { parts.append(platform == .iPhone ? signInPhone : signInMac) }
        return joined(parts)
    }
}
```

- [ ] **Step 6: Lien Soutien du Mac** — dans `src/HydroBar/HydroBar/SupportSettingsPage.swift`, remplacer `open("https://apps.apple.com/app/id6822246305")` par `NSWorkspace.shared.open(AppLinks.appStore)`. Vérifier : `grep -rn "6822246305" src/HydroBar --include=*.swift` ne rend que `HydroBarCore/AlsoPage.swift` et le test.

- [ ] **Step 7: Chaînes de la page**

```bash
mkdir -p build/strings
cat > build/strings/also.json <<'EOF'
[
  {"key": "And Also", "comment": "Onboarding: title of the last step (things to know, nothing to set)",
   "de": "Und außerdem", "es": "Y además", "fr": "Et aussi", "it": "E inoltre", "ja": "ほかにも",
   "nl": "En verder", "pt": "E mais", "zh-Hans": "还有这些"},
  {"key": "Three things to know, nothing to set.", "comment": "Onboarding: subtitle of the last step",
   "de": "Drei Dinge, die du wissen solltest – nichts einzustellen.", "es": "Tres cosas que saber, nada que configurar.",
   "fr": "Trois choses à savoir, rien à régler.", "it": "Tre cose da sapere, niente da impostare.",
   "ja": "知っておきたい3つのこと。設定は不要です。", "nl": "Drie dingen om te weten, niets om in te stellen.",
   "pt": "Três coisas para saber, nada para configurar.", "zh-Hans": "三件事值得了解，无需任何设置。"},
  {"key": "One-week challenges, at your own pace. For example: “%@”.",
   "comment": "Onboarding last step, Challenges card; %@ is a challenge name",
   "de": "Challenges für eine Woche, in deinem Tempo. Zum Beispiel: „%@“.",
   "es": "Retos de una semana, a tu ritmo. Por ejemplo: «%@».",
   "fr": "Des défis d'une semaine, à votre rythme. Par exemple : « %@ ».",
   "it": "Sfide di una settimana, al tuo ritmo. Per esempio: «%@».",
   "ja": "1週間のチャレンジを、自分のペースで。たとえば「%@」。",
   "nl": "Uitdagingen van een week, in je eigen tempo. Bijvoorbeeld: ‘%@’.",
   "pt": "Desafios de uma semana, no seu ritmo. Por exemplo: “%@”.",
   "zh-Hans": "为期一周的挑战，按你的节奏来。例如“%@”。"},
  {"key": "In Settings, Hydration page.", "comment": "Onboarding last step on Mac: where to find challenges",
   "de": "In den Einstellungen, Seite „Trinken“.", "es": "En Configuración, página Hidratación.",
   "fr": "Dans Réglages, page Hydratation.", "it": "In Impostazioni, pagina Idratazione.",
   "ja": "設定の「水分補給」ページにあります。", "nl": "In Instellingen, pagina Hydratatie.",
   "pt": "Em Configurações, página Hidratação.", "zh-Hans": "在设置的“饮水”页面中。"},
  {"key": "See Challenges", "comment": "Button: closes the onboarding and opens the challenge list",
   "de": "Challenges ansehen", "es": "Ver retos", "fr": "Voir les défis", "it": "Vedi le sfide",
   "ja": "チャレンジを見る", "nl": "Uitdagingen bekijken", "pt": "Ver desafios", "zh-Hans": "查看挑战"},
  {"key": "Everywhere", "comment": "Onboarding last step: title of the quick add card",
   "de": "Überall", "es": "En todas partes", "fr": "Partout", "it": "Ovunque", "ja": "どこからでも",
   "nl": "Overal", "pt": "Em qualquer lugar", "zh-Hans": "随处可用"},
  {"key": "Add a glass from the widget, Control Center or Siri: “%@”.",
   "comment": "Onboarding last step on iPhone, quick add card; %@ is the Siri phrase",
   "de": "Füge ein Glas über das Widget, das Kontrollzentrum oder Siri hinzu: „%@“.",
   "es": "Añade un vaso desde el widget, el Centro de control o Siri: «%@».",
   "fr": "Ajoutez un verre depuis le widget, le Centre de contrôle ou Siri : « %@ ».",
   "it": "Aggiungi un bicchiere dal widget, dal Centro di Controllo o con Siri: «%@».",
   "ja": "ウィジェット、コントロールセンター、Siriから1杯追加できます：「%@」。",
   "nl": "Voeg een glas toe via de widget, het bedieningspaneel of Siri: ‘%@’.",
   "pt": "Adicione um copo pelo widget, pela Central de Controle ou pela Siri: “%@”.",
   "zh-Hans": "可以通过小组件、控制中心或 Siri 添加一杯：“%@”。"},
  {"key": "Add a glass with a keyboard shortcut, the desktop widget, the Shortcuts app or Siri.",
   "comment": "Onboarding last step on Mac, quick add card",
   "de": "Füge ein Glas per Tastaturkurzbefehl, über das Schreibtisch-Widget, die Kurzbefehle-App oder Siri hinzu.",
   "es": "Añade un vaso con un atajo de teclado, el widget del escritorio, la app Atajos o Siri.",
   "fr": "Ajoutez un verre avec un raccourci clavier, le widget du bureau, l'app Raccourcis ou Siri.",
   "it": "Aggiungi un bicchiere con un'abbreviazione da tastiera, il widget della scrivania, l'app Comandi o Siri.",
   "ja": "キーボードショートカット、デスクトップウィジェット、ショートカットApp、Siriから1杯追加できます。",
   "nl": "Voeg een glas toe met een toetscombinatie, de bureaubladwidget, de Opdrachten-app of Siri.",
   "pt": "Adicione um copo com um atalho de teclado, o widget da mesa, o app Atalhos ou a Siri.",
   "zh-Hans": "可以通过键盘快捷键、桌面小组件、“快捷指令” App 或 Siri 添加一杯。"},
  {"key": "Add water in HydroBar",
   "comment": "Siri phrase quoted in the app; must match “Add water in ${applicationName}” in AppShortcuts.xcstrings",
   "de": "Füge Wasser in HydroBar hinzu", "es": "Añade agua en HydroBar", "fr": "Ajoute de l'eau dans HydroBar",
   "it": "Aggiungi acqua in HydroBar", "ja": "HydroBarで水を追加", "nl": "Voeg water toe in HydroBar",
   "pt": "Adicionar água no HydroBar", "zh-Hans": "在 HydroBar 中添加水"},
  {"key": "The Other Device", "comment": "Onboarding last step: title of the card about the other device",
   "de": "Das andere Gerät", "es": "El otro dispositivo", "fr": "L'autre appareil", "it": "L'altro dispositivo",
   "ja": "もう一方のデバイス", "nl": "Het andere apparaat", "pt": "O outro dispositivo", "zh-Hans": "另一台设备"},
  {"key": "HydroBar is also on Mac, in the menu bar.", "comment": "Onboarding last step on iPhone: the Mac app",
   "de": "HydroBar gibt es auch für den Mac, in der Menüleiste.",
   "es": "HydroBar también está en el Mac, en la barra de menús.",
   "fr": "HydroBar existe aussi sur Mac, dans la barre des menus.",
   "it": "HydroBar è disponibile anche su Mac, nella barra dei menu.",
   "ja": "HydroBarはMacのメニューバーでも使えます。", "nl": "HydroBar is er ook voor de Mac, in de menubalk.",
   "pt": "O HydroBar também está no Mac, na barra de menus.", "zh-Hans": "HydroBar 也有 Mac 版，位于菜单栏中。"},
  {"key": "HydroBar is also on iPhone.", "comment": "Onboarding last step on Mac: the iPhone app",
   "de": "HydroBar gibt es auch für das iPhone.", "es": "HydroBar también está en el iPhone.",
   "fr": "HydroBar existe aussi sur iPhone.", "it": "HydroBar è disponibile anche su iPhone.",
   "ja": "HydroBarはiPhoneでも使えます。", "nl": "HydroBar is er ook voor de iPhone.",
   "pt": "O HydroBar também está no iPhone.", "zh-Hans": "HydroBar 也有 iPhone 版。"},
  {"key": "Everything syncs through iCloud, no account needed.", "comment": "Onboarding last step: iCloud sync, no HydroBar account",
   "de": "Alles wird über iCloud synchronisiert, ganz ohne Konto.", "es": "Todo se sincroniza con iCloud, sin crear cuenta.",
   "fr": "Tout se synchronise par iCloud, sans compte.", "it": "Tutto si sincronizza con iCloud, senza account.",
   "ja": "すべてiCloudで同期されます。アカウント登録は不要です。", "nl": "Alles synchroniseert via iCloud, zonder account.",
   "pt": "Tudo é sincronizado pelo iCloud, sem precisar de conta.", "zh-Hans": "一切通过 iCloud 同步，无需注册账户。"},
  {"key": "Sign in to iCloud in Settings to sync.", "comment": "Onboarding last step on iPhone, when no iCloud account",
   "de": "Melde dich in den Einstellungen bei iCloud an, um zu synchronisieren.",
   "es": "Inicia sesión en iCloud en Ajustes para sincronizar.",
   "fr": "Connectez-vous à iCloud dans Réglages pour synchroniser.",
   "it": "Accedi a iCloud in Impostazioni per sincronizzare.",
   "ja": "同期するには、設定でiCloudにサインインしてください。",
   "nl": "Log in bij iCloud in Instellingen om te synchroniseren.",
   "pt": "Inicie sessão no iCloud em Ajustes para sincronizar.", "zh-Hans": "请在“设置”中登录 iCloud 以同步。"},
  {"key": "Sign in to iCloud in System Settings to sync.", "comment": "Onboarding last step on Mac, when no iCloud account",
   "de": "Melde dich in den Systemeinstellungen bei iCloud an, um zu synchronisieren.",
   "es": "Inicia sesión en iCloud en Ajustes del Sistema para sincronizar.",
   "fr": "Connectez-vous à iCloud dans Réglages Système pour synchroniser.",
   "it": "Accedi a iCloud in Impostazioni di Sistema per sincronizzare.",
   "ja": "同期するには、システム設定でiCloudにサインインしてください。",
   "nl": "Log in bij iCloud in Systeeminstellingen om te synchroniseren.",
   "pt": "Inicie sessão no iCloud em Ajustes do Sistema para sincronizar.", "zh-Hans": "请在“系统设置”中登录 iCloud 以同步。"},
  {"key": "Send the Link", "comment": "Button: shares the App Store link",
   "de": "Link senden", "es": "Enviar el enlace", "fr": "Envoyer le lien", "it": "Invia il link",
   "ja": "リンクを送信", "nl": "Link versturen", "pt": "Enviar o link", "zh-Hans": "发送链接"},
  {"key": "Open in the App Store", "comment": "Button: opens the App Store page of HydroBar",
   "de": "Im App Store öffnen", "es": "Abrir en el App Store", "fr": "Ouvrir dans l'App Store",
   "it": "Apri nell'App Store", "ja": "App Storeで開く", "nl": "Open in de App Store", "pt": "Abrir na App Store",
   "zh-Hans": "在 App Store 中打开"},
  {"key": "Scan with your iPhone", "comment": "Caption under the QR code of the App Store page (Mac)",
   "de": "Mit dem iPhone scannen", "es": "Escanéalo con el iPhone", "fr": "Scannez avec l'iPhone",
   "it": "Scansiona con l'iPhone", "ja": "iPhoneでスキャン", "nl": "Scan met je iPhone", "pt": "Escaneie com o iPhone",
   "zh-Hans": "用 iPhone 扫描"},
  {"key": "Free, no subscription.", "comment": "Onboarding last step: footnote",
   "de": "Kostenlos, ohne Abo.", "es": "Gratis, sin suscripción.", "fr": "Gratuit, sans abonnement.",
   "it": "Gratis, senza abbonamento.", "ja": "無料、サブスクリプションなし。", "nl": "Gratis, zonder abonnement.",
   "pt": "Grátis, sem assinatura.", "zh-Hans": "免费，无需订阅。"}
]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/also.json
```

Expected: `✓ 19 clé(s)`. (« Challenges » existe déjà, même commentaire : rien à ajouter.)

- [ ] **Step 8: Phrases Siri traduites** — créer `src/HydroBar/HydroBarIntents/AppShortcuts.xcstrings` (dossier synchronisé dans les deux apps, à côté de `HydroBarShortcuts`) :

```bash
python3 -I - src/HydroBar/HydroBarIntents/AppShortcuts.xcstrings <<'EOF'
import json, sys
path = sys.argv[1]
phrases = {
    "Log a drink in ${applicationName}": {
        "de": "Trage ein Getränk in ${applicationName} ein", "es": "Registra una bebida en ${applicationName}",
        "fr": "Note une boisson dans ${applicationName}", "it": "Registra una bevanda in ${applicationName}",
        "ja": "${applicationName}で飲み物を記録", "nl": "Registreer een drankje in ${applicationName}",
        "pt": "Registrar uma bebida no ${applicationName}", "zh-Hans": "在 ${applicationName} 中记录饮品"},
    "Add water in ${applicationName}": {
        "de": "Füge Wasser in ${applicationName} hinzu", "es": "Añade agua en ${applicationName}",
        "fr": "Ajoute de l'eau dans ${applicationName}", "it": "Aggiungi acqua in ${applicationName}",
        "ja": "${applicationName}で水を追加", "nl": "Voeg water toe in ${applicationName}",
        "pt": "Adicionar água no ${applicationName}", "zh-Hans": "在 ${applicationName} 中添加水"},
    "How much have I drunk in ${applicationName}": {
        "de": "Wie viel habe ich in ${applicationName} getrunken", "es": "Cuánto he bebido en ${applicationName}",
        "fr": "Combien j'ai bu dans ${applicationName}", "it": "Quanto ho bevuto in ${applicationName}",
        "ja": "${applicationName}で今日どれだけ飲んだ", "nl": "Hoeveel heb ik gedronken in ${applicationName}",
        "pt": "Quanto eu bebi no ${applicationName}", "zh-Hans": "我在 ${applicationName} 中喝了多少"},
    "${applicationName} status": {
        "de": "${applicationName} Status", "es": "Estado de ${applicationName}", "fr": "État de ${applicationName}",
        "it": "Stato di ${applicationName}", "ja": "${applicationName}の状況", "nl": "Status van ${applicationName}",
        "pt": "Status do ${applicationName}", "zh-Hans": "${applicationName} 状态"},
    "Undo last drink in ${applicationName}": {
        "de": "Letztes Getränk in ${applicationName} widerrufen", "es": "Deshaz la última bebida en ${applicationName}",
        "fr": "Annule la dernière boisson dans ${applicationName}", "it": "Annulla l'ultima bevanda in ${applicationName}",
        "ja": "${applicationName}で最後の飲み物を取り消す", "nl": "Maak het laatste drankje ongedaan in ${applicationName}",
        "pt": "Desfazer a última bebida no ${applicationName}", "zh-Hans": "在 ${applicationName} 中撤销上一杯"},
}
catalog = {"sourceLanguage": "en", "strings": {}, "version": "1.0"}
for key, values in phrases.items():
    catalog["strings"][key] = {"localizations": {
        lang: {"stringUnit": {"state": "translated", "value": value}} for lang, value in values.items()}}
with open(path, "w", encoding="utf-8") as f:
    f.write(json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "), sort_keys=True))
print("✓ 5 phrases")
EOF
```

- [ ] **Step 9: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/AlsoPageTests`, IOS, puis `find build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app -path "*fr.lproj*" -name "AppShortcuts*"`, GARDES, `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarCore/OnboardingStep.swift src/HydroBar/HydroBarCore/AlsoPage.swift src/HydroBar/HydroBarUI/AlsoPageText.swift src/HydroBar/HydroBarTests/AlsoPageTests.swift`
Expected: `TEST SUCCEEDED` ; `BUILD SUCCEEDED` ; `find` rend un fichier `fr.lproj/AppShortcuts.strings` (catalogue compilé dans l'app) ; gardes OK ; swiftlint muet.

- [ ] **Step 10: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `passedTests` = base + 25.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarCore/OnboardingStep.swift src/HydroBar/HydroBarCore/AlsoPage.swift \
  src/HydroBar/HydroBarUI/AlsoPageText.swift src/HydroBar/HydroBarIntents/AppShortcuts.xcstrings \
  src/HydroBar/HydroBar/SupportSettingsPage.swift src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/AlsoPageTests.swift
git commit -m "$(cat <<'EOF'
Accueil « Et aussi » : étapes, lien App Store, textes et phrases Siri traduites

OnboardingStep (5 étapes), AppLinks.appStore en un seul endroit, la carte
« L'autre appareil » selon la synchro, 19 chaînes en 9 langues. Les phrases
Siri, déclarées en anglais seulement, reçoivent AppShortcuts.xcstrings ; un
test garde la phrase citée identique à la phrase déclarée.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 5: Page « Et aussi » sur iPhone et Mac (l'accueil passe à 5 étapes)

**Files:**
- Modify: `src/HydroBar/HydroBarUI/OnboardingView.swift` (stepCount, switch Mac, `alsoStep` Mac, `onShowChallenges`, `finishOnboarding(showingChallenges:)`, `applyDebugStep` commun)
- Modify: `src/HydroBar/HydroBarUI/OnboardingView+iOS.swift` (switch, `onShowChallenges`, `stepLayout`/`finish` internes)
- Create: `src/HydroBar/HydroBarUI/OnboardingAlsoStep+iOS.swift`
- Create: `src/HydroBar/HydroBar/QRCode.swift`
- Create: `src/HydroBar/HydroBar/OnboardingAlsoStepMac.swift`
- Test: `src/HydroBar/HydroBarTests/OnboardingAlsoTests.swift`

**Interfaces:**
- Consumes: `OnboardingStep`, `AlsoPage`, `AlsoPageText`, `AppLinks.appStore` (tâche 4), `AppSync.coordinator: SyncCoordinator` (`@Published private(set) var state: SyncState`), `Brand.*`, `BrandFonts`, `PressableStyle`, `Theme.Font.*`, `Theme.Radius.card`.
- Produces:
  - `OnboardingView.onShowChallenges: (() -> Void)?` (paramètre du memberwise init, après `onFinish`, `nil` par défaut ; le Mac ne le passe pas). Appelé juste avant `onFinish` quand « Voir les défis » termine l'accueil.
  - `PhoneOnboardingView.init(…, onFinish:, onShowChallenges:)`, `func stepLayout(title:subtitle:content:)` et `func finish(showingChallenges: Bool = false)` internes, `var iosAlsoStep: some View`.
  - `struct AlsoCard<Footer: View>`, `struct AlsoCardButtonLabel`, `struct PhoneOtherDeviceCard` (iPhone).
  - `enum QRCode { static func cgImage(for url: URL) -> CGImage? }`, `struct QRCodeView` (Mac, 88 pt), `struct MacAlsoCards` (Mac).

- [ ] **Step 1: Écrire les tests (RED)** — `src/HydroBar/HydroBarTests/OnboardingAlsoTests.swift` :

```swift
//
//  OnboardingAlsoTests.swift
//  HydroBarTests
//
//  L'accueil à cinq étapes (spec 2026-12-21 § 2.1) et le code QR du Mac.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct OnboardingAlsoTests {
    /// Les rappels ne sont plus la dernière étape : « Suivant », quelle que soit la raison.
    @Test func remindersStepSaysNext() {
        let next = String(localized: "Next", comment: "Onboarding navigation")
        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: nil) == next)
        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: .habit) == next)
    }

    @Test func qrCodeEncodesTheAppStoreLinkAsASquare() throws {
        let image = try #require(QRCode.cgImage(for: AppLinks.appStore))
        #expect(image.width == image.height)
        #expect(image.width >= 21)
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/OnboardingAlsoTests`
Expected: `TEST FAILED` à la compilation (`cannot find 'QRCode' in scope`).

- [ ] **Step 3: Code QR (Mac)** — `src/HydroBar/HydroBar/QRCode.swift` :

```swift
//
//  QRCode.swift
//  HydroBar
//
//  Le code QR de la fiche App Store sur la page « Et aussi » du Mac (spec
//  2026-12-21 § 2.2) : généré localement par Core Image, un pixel par module,
//  agrandi sans lissage. Décoratif pour VoiceOver : le lien est aussi un bouton.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

enum QRCode {
    /// Le code de `url`, un pixel par module ; `nil` si Core Image échoue.
    static func cgImage(for url: URL) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(url.absoluteString.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}

struct QRCodeView: View {
    private let image: CGImage?
    private let side: CGFloat

    init(url: URL, side: CGFloat = 88) {
        image = QRCode.cgImage(for: url)
        self.side = side
    }

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: side, height: side)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white))
                .accessibilityHidden(true)
        }
    }
}
```

- [ ] **Step 4: Cartes du Mac** — `src/HydroBar/HydroBar/OnboardingAlsoStepMac.swift` :

```swift
//
//  OnboardingAlsoStepMac.swift
//  HydroBar
//
//  Les trois cartes de la page « Et aussi » sur Mac (spec 2026-12-21 § 2.2,
//  écarts 2 et 5) : où trouver les défis, la saisie rapide, et l'iPhone avec
//  un code QR vers la fiche App Store, à droite de la carte. Rien à régler.
//

import SwiftUI

struct MacAlsoCards: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            card(symbol: "flag.checkered", title: AlsoPageText.challengesTitle,
                 message: AlsoPageText.joined([AlsoPageText.challengesBody, AlsoPageText.challengesMacHint]))
            card(symbol: "keyboard", title: AlsoPageText.everywhereTitle, message: AlsoPageText.everywhereMac)
            otherDeviceCard
            Text(verbatim: AlsoPageText.free)
                .font(Theme.Font.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var otherDeviceCard: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                cardText(symbol: "iphone", title: AlsoPageText.otherDeviceTitle,
                         message: AlsoPageText.otherDeviceBody(platform: .mac, note: AlsoPage.syncNote(for: sync.state)))
                Link(AlsoPageText.openInAppStore, destination: AppLinks.appStore)
                    .font(Theme.Font.bodyMedium)
            }
            Spacer(minLength: 0)
            VStack(spacing: 4) {
                QRCodeView(url: AppLinks.appStore)
                Text(verbatim: AlsoPageText.scanWithIPhone)
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(width: 100)
            }
            .accessibilityHidden(true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
    }

    private func card(symbol: String, title: String, message: String) -> some View {
        cardText(symbol: symbol, title: title, message: message)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
    }

    private func cardText(symbol: String, title: String, message: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(Theme.Font.bodyEmphasis)
                Text(verbatim: message)
                    .font(Theme.Font.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Theme.water)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .fill(Color.primary.opacity(0.05))
    }
}
```

- [ ] **Step 5: `OnboardingView` à cinq étapes** — dans `src/HydroBar/HydroBarUI/OnboardingView.swift` :

En-tête, remplacer le paragraphe « Quatre écrans … » par :

```swift
//  Cinq écrans : la raison (« Qu'est-ce qui vous amène ? »), l'objectif
//  (avec la suggestion de F21, ajustée par la raison), les presets, les
//  rappels, et « Et aussi » (trois choses à savoir, rien à régler, spec
//  2026-12-21). C'est au quatrième, et seulement si l'utilisateur active les
//  rappels, que l'autorisation des notifications est demandée.
```

Après `let onFinish: () -> Void` :

```swift
    /// iPhone : « Voir les défis » de la page « Et aussi ». Appelé juste avant
    /// `onFinish` ; l'hôte ouvre les défis une fois l'accueil fermé. Le Mac ne
    /// le passe pas.
    var onShowChallenges: (() -> Void)?
```

Remplacer `private let stepCount = 4` par `private let stepCount = OnboardingStep.count`.

Remplacer le `switch step { … }` du corps Mac par :

```swift
                    switch OnboardingStep(rawValue: step) ?? .reason {
                    case .reason: reasonStep
                    case .goal: goalStep
                    case .presets: presetsStep
                    case .reminders: remindersStep
                    case .also: alsoStep
                    }
```

et, après `.frame(width: 440, height: 400)`, ajouter `.onAppear(perform: applyDebugStep)`.

Après le bloc `// MARK: Étape 4` (avant `// MARK: Pied de page`), ajouter :

```swift
    // MARK: Étape 5 — et aussi

    #if os(macOS)
    private var alsoStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: AlsoPageText.title, subtitle: AlsoPageText.subtitle)
            MacAlsoCards(sync: AppSync.coordinator)
        }
    }
    #endif
```

Remplacer `finishOnboarding()` par :

```swift
    /// « Done » (ou « Voir les défis ») : la raison est enregistrée et `track`
    /// masque la série, puis l'hôte ferme l'accueil (et écrit
    /// hasCompletedOnboarding). Les défis s'ouvrent après, chez l'hôte.
    private func finishOnboarding(showingChallenges: Bool = false) {
        manager.completeOnboarding(with: reason)
        if showingChallenges { onShowChallenges?() }
        onFinish()
    }
```

Après `formatForInput`/`updatePreset` (fin de la structure, avant l'accolade fermante), déplacer `applyDebugStep` hors du bloc iPhone, sous cette forme :

```swift
    /// Debug : `-HBOnboardingStep 1…5` ouvre l'accueil à une étape donnée
    /// (iPhone et Mac), et `-HBUsageReason forget|habit|active|medical|track`
    /// y présélectionne une raison, pour les captures et la recette.
    private func applyDebugStep() {
        #if DEBUG
        if let index = OnboardingStep.debugIndex(requested: UserDefaults.standard.integer(forKey: "HBOnboardingStep")) {
            step = index
        }
        if let raw = UserDefaults.standard.string(forKey: "HBUsageReason"),
           let preset = UsageReason(rawValue: raw) {
            reason = preset
        }
        #endif
    }
```

Dans l'extension iPhone, supprimer l'ancienne `applyDebugStep` et son commentaire, et remplacer `onFinish: finishOnboarding)` dans `iosBody` par :

```swift
                            onFinish: { finishOnboarding() },
                            onShowChallenges: onShowChallenges == nil ? nil : { finishOnboarding(showingChallenges: true) })
```

- [ ] **Step 6: `PhoneOnboardingView`** — dans `src/HydroBar/HydroBarUI/OnboardingView+iOS.swift` :

Après `let onFinish: () -> Void` :

```swift
    /// « Voir les défis » (page « Et aussi ») ; `nil` : pas de bouton.
    let onShowChallenges: (() -> Void)?
```

Dans l'init écrit à la main, remplacer `onFinish: @escaping () -> Void) {` par `onFinish: @escaping () -> Void, onShowChallenges: (() -> Void)?) {` et ajouter `self.onShowChallenges = onShowChallenges` après `self.onFinish = onFinish`.

Remplacer le `switch step { … }` du corps par :

```swift
                        switch OnboardingStep(rawValue: step) ?? .reason {
                        case .reason: iosReasonStep
                        case .goal: iosGoalStep
                        case .presets: iosPresetsStep
                        case .reminders: iosRemindersStep
                        case .also: iosAlsoStep
                        }
```

Commentaire de `progressRow` : « rempli d'un cinquième par étape, et « Step 1 of 5 ». »

Rendre internes les deux utilitaires appelés depuis le nouveau fichier : `private func stepLayout<Content: View>(` → `func stepLayout<Content: View>(` (commentaire : « Mise en page commune aux cinq étapes »), et remplacer `finish()` par :

```swift
    /// « Done » ou « Voir les défis » : l'anneau grandit et s'efface, puis
    /// l'accueil se ferme. Un second appui pendant l'envol ne fait rien :
    /// `onFinish` (ou `onShowChallenges`) n'est appelé qu'une fois.
    func finish(showingChallenges: Bool = false) {
        guard !isFinishing else { return }
        dismissKeyboard()
        let close = showingChallenges ? (onShowChallenges ?? onFinish) : onFinish
        if reduceMotion {
            isFinishing = true
            close()
            return
        }
        withAnimation(Brand.uiCurve(0.6), completionCriteria: .logicallyComplete) {
            isFinishing = true
        } completion: {
            close()
        }
    }
```

(`iosFooter` appelle toujours `finish()` ; `isLast` suit `stepCount`, donc « Terminé » passe sur la page « Et aussi » et l'étape des rappels dit « Suivant ».)

- [ ] **Step 7: La page iPhone** — `src/HydroBar/HydroBarUI/OnboardingAlsoStep+iOS.swift` :

```swift
//
//  OnboardingAlsoStep+iOS.swift
//  HydroBar
//
//  La page « Et aussi » de l'accueil iPhone (spec 2026-12-21 § 2) : trois
//  cartes à lire, rien à régler, sur `Brand.inset` comme les autres cartes
//  de l'accueil. « Voir les défis » termine l'accueil comme « Terminé »,
//  puis l'hôte ouvre le choix des défis.
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    var iosAlsoStep: some View {
        stepLayout(title: AlsoPageText.title, subtitle: AlsoPageText.subtitle) {
            AlsoCard(symbol: "flag.checkered", title: AlsoPageText.challengesTitle,
                     message: AlsoPageText.challengesBody) {
                if onShowChallenges != nil {
                    Button { finish(showingChallenges: true) } label: {
                        AlsoCardButtonLabel(title: AlsoPageText.seeChallenges, systemImage: "arrow.right")
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            AlsoCard(symbol: "square.grid.2x2", title: AlsoPageText.everywhereTitle,
                     message: AlsoPageText.everywherePhone) { EmptyView() }
            PhoneOtherDeviceCard(sync: AppSync.coordinator)
            Text(verbatim: AlsoPageText.free)
                .font(BrandFonts.text(15, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }
}

/// Une carte de la page : symbole, titre, une ou deux phrases, et un bouton s'il y a lieu.
struct AlsoCard<Footer: View>: View {
    let symbol: String
    let title: String
    let message: String
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Brand.waterLight)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Brand.pillFill))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: title)
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: message)
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            footer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
    }
}

/// Le bouton secondaire d'une carte, habillé comme « Retour » du pied de page.
struct AlsoCardButtonLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Label(title, systemImage: systemImage)
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .callout))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(shape.fill(Brand.glassControl))
            .overlay(shape.strokeBorder(Brand.glassControlRim, lineWidth: 1))
            .contentShape(shape)
    }
}

/// « L'autre appareil » : suit l'état de la synchro (sans compte iCloud,
/// synchro coupée) et partage le lien de la fiche App Store.
struct PhoneOtherDeviceCard: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        AlsoCard(symbol: "laptopcomputer", title: AlsoPageText.otherDeviceTitle,
                 message: AlsoPageText.otherDeviceBody(platform: .iPhone, note: AlsoPage.syncNote(for: sync.state))) {
            ShareLink(item: AppLinks.appStore) {
                AlsoCardButtonLabel(title: AlsoPageText.sendLink, systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PressableStyle())
        }
    }
}
#endif
```

- [ ] **Step 8: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/OnboardingAlsoTests`, IOS, `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarUI/OnboardingView.swift src/HydroBar/HydroBarUI/OnboardingAlsoStep+iOS.swift src/HydroBar/HydroBar/QRCode.swift src/HydroBar/HydroBar/OnboardingAlsoStepMac.swift src/HydroBar/HydroBarTests/OnboardingAlsoTests.swift`
Expected: `TEST SUCCEEDED` (le build de test compile aussi la page Mac), `BUILD SUCCEEDED`, swiftlint muet sur ces fichiers.

- [ ] **Step 9: Contrôle visuel iPhone** — SIM, puis :

```bash
for STEP in 4 5; do
  xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBScreen onboarding -HBOnboardingStep $STEP -HBSync off && sleep 4
  xcrun simctl io $DEV screenshot build/shot-also-$STEP.png
done
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBScreen onboarding -HBOnboardingStep 5 -HBSyncState noaccount && sleep 4
xcrun simctl io $DEV screenshot build/shot-also-noaccount.png
```

Expected : étape 4 « Étape 4 sur 5 », bouton « Suivant » ; étape 5 « Et aussi », trois cartes, « Voir les défis » sur la carte Défis, « Envoyer le lien » sur la dernière, « Gratuit, sans abonnement. », bouton « Terminé » ; avec `-HBSync off` aucune phrase sur la synchro ; avec `noaccount` la phrase « Connectez-vous à iCloud dans Réglages… » (si l'état de débogage ne s'applique pas avant la synchro, le noter pour la recette au lieu de corriger ici).

- [ ] **Step 10: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `passedTests` = base + 27.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarUI/OnboardingView.swift src/HydroBar/HydroBarUI/OnboardingView+iOS.swift \
  src/HydroBar/HydroBarUI/OnboardingAlsoStep+iOS.swift src/HydroBar/HydroBar/QRCode.swift \
  src/HydroBar/HydroBar/OnboardingAlsoStepMac.swift src/HydroBar/HydroBarTests/OnboardingAlsoTests.swift
git commit -m "$(cat <<'EOF'
Accueil : page « Et aussi » en cinquième étape, iPhone et Mac

Trois cartes à lire, rien à régler : défis, partout, l'autre appareil.
iPhone : « Voir les défis » et « Envoyer le lien » ; Mac : code QR Core
Image vers la fiche App Store et « Ouvrir dans l'App Store ». Les rappels
disent « Suivant » ; -HBOnboardingStep 1…5, Mac compris.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 6: « Voir les défis » ferme l'accueil et ouvre le choix des défis (iPhone)

**Files:**
- Create: `src/HydroBar/HydroBariOS/ChallengeChooserSheet.swift`
- Modify: `src/HydroBar/HydroBariOS/ChallengeCard.swift:67-76` (utilise la feuille extraite)
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (`RootView` : états, `onShowChallenges`, `onDismiss` de l'accueil, feuille)

**Interfaces:**
- Consumes: `ChallengesSettingsForm(manager:)`, `OnboardingView(manager:onFinish:onShowChallenges:)` (tâche 5).
- Produces: `struct ChallengeChooserSheet: View { @ObservedObject var manager: HydrationManager }` — `NavigationStack` + `ChallengesSettingsForm` + « Terminé » (`dismiss()`). Utilisée aussi par l'astuce Défis (tâche 8).

Pas de test unitaire : c'est du câblage de vues (ouverture d'une feuille après la fermeture d'une autre). La vérification est la compilation et le contrôle au simulateur ci-dessous, repris en recette § 17.

- [ ] **Step 1: Extraire la feuille** — `src/HydroBar/HydroBariOS/ChallengeChooserSheet.swift` :

```swift
//
//  ChallengeChooserSheet.swift
//  HydroBariOS
//
//  Le choix des défis en feuille (le contenu de Réglages › Défis) : ouvert
//  par « Choisir un défi » de la pastille, par « Voir les défis » de
//  l'accueil et par l'astuce Défis (spec 2026-12-21, écarts 1 et 9).
//

import SwiftUI

struct ChallengeChooserSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ChallengesSettingsForm(manager: manager)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { dismiss() } label: { Text("Done", comment: "Button to close a sheet") }
                    }
                }
        }
    }
}
```

Dans `src/HydroBar/HydroBariOS/ChallengeCard.swift`, remplacer :

```swift
        .sheet(isPresented: $showsChooser) {
            NavigationStack {
                ChallengesSettingsForm(manager: manager)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { showsChooser = false } label: { Text("Done", comment: "Button to close a sheet") }
                        }
                    }
            }
        }
```

par :

```swift
        .sheet(isPresented: $showsChooser) { ChallengeChooserSheet(manager: manager) }
```

- [ ] **Step 2: Brancher `RootView`** — dans `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` :

Après `@State private var showsOnboarding = false` :

```swift
    /// « Voir les défis » de l'accueil : le choix des défis s'ouvre une fois
    /// l'accueil descendu (spec 2026-12-21 § 2.3, écart 1).
    @State private var opensChallengesAfterOnboarding = false
    @State private var showsChallengeChooser = false
```

Dans `TodayView(…)`, remplacer `isCovered: showsOnboarding || page != .today) {` par `isCovered: showsOnboarding || showsChallengeChooser || page != .today) {`.

Remplacer :

```swift
            .fullScreenCover(isPresented: $showsOnboarding) {
                OnboardingView(manager: manager) {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }
```

par :

```swift
            .fullScreenCover(isPresented: $showsOnboarding, onDismiss: openChallengesIfAsked) {
                OnboardingView(manager: manager, onFinish: {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }, onShowChallenges: { opensChallengesAfterOnboarding = true })
```

Juste après la fermeture de ce `.fullScreenCover { … }` (avant `.alert(`), ajouter :

```swift
            .sheet(isPresented: $showsChallengeChooser) { ChallengeChooserSheet(manager: manager) }
```

Après `showOnboardingIfNeeded(_:)`, ajouter :

```swift
    /// Après « Voir les défis » : la feuille des défis, l'accueil fermé.
    private func openChallengesIfAsked() {
        guard opensChallengesAfterOnboarding else { return }
        opensChallengesAfterOnboarding = false
        showsChallengeChooser = true
    }
```

- [ ] **Step 3: Compiler**

Run: IOS puis TEST
Expected: `BUILD SUCCEEDED` ; `TEST SUCCEEDED` (le Mac n'est pas touché ; COMPTE inchangé, base + 27).

- [ ] **Step 4: Contrôle au simulateur** — SIM, puis :

```bash
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBScreen onboarding -HBOnboardingStep 5 -HBSync off && sleep 4
```

Toucher « Voir les défis » dans le simulateur (ou, si l'interaction n'est pas possible, le noter pour la recette § 17), attendre 2 s puis `xcrun simctl io $DEV screenshot build/shot-also-challenges.png`.
Expected : l'anneau s'envole, l'accueil se ferme, la feuille « Défis » (deux groupes, « Terminé ») s'ouvre sur Aujourd'hui ; « Terminé » la ferme ; aucun défi n'est lancé.

- [ ] **Step 5: Commit**

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBariOS/ChallengeChooserSheet.swift src/HydroBar/HydroBariOS/ChallengeCard.swift \
  src/HydroBar/HydroBariOS/HydroBariOSApp.swift
git commit -m "$(cat <<'EOF'
Accueil : « Voir les défis » ferme l'accueil et ouvre le choix des défis

La feuille de choix (Réglages › Défis) est extraite de la pastille en
ChallengeChooserSheet ; RootView l'ouvre quand l'accueil est descendu.
Aucun défi n'est lancé.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 7: Règles des astuces (Core) et relevés des prises

**Files:**
- Create: `src/HydroBar/HydroBarCore/TipRules.swift` (`TipFacts`, `TipRules`, `TipScene`, `TipGate`, `TipLedger`)
- Modify: `src/HydroBar/HydroBarCore/SupportPack.swift` (jour de la mention Soutien)
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Tips.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (`applyPendingWidgetDrinks`)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift` (`startChallenge`)
- Modify: `src/HydroBar/HydroBarIntents/HydroBarIntents.swift` (`LogWaterIntent`, `LogPresetIntent`)
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (`didAdd`, une ligne)
- Modify: `src/HydroBar/HydroBariOS/TodayView+Invitations.swift` (jour de la mention)
- Test: `src/HydroBar/HydroBarTests/TipRulesTests.swift`

**Interfaces:**
- Consumes: `manager.daysWithIntake`, `Milestones.hasClosedRing(entries:todayAmountMl:todayGoalMl:)`, `manager.historyEntries`, `manager.activeChallenge`, `manager.challengeHistory`, `ReviewPrompt.lastRecord(in:)?.date`.
- Produces:
  - `struct TipFacts: Equatable { var daysOfUse: Int; var goalReachedOnce: Bool; var inAppAdds: Int; var challengeEverStarted: Bool; var usedQuickAdd: Bool }`
  - `enum TipRules { enum Kind: CaseIterable { case widget, challenges, quickAdd }; static let challengesMinDays = 3; static let quickAddMinInAppAdds = 10; static func isEligible(_:facts:) -> Bool; static func isSpent(_:facts:) -> Bool }`
  - `struct TipScene: Equatable { var isCalm: Bool; var plateShown: Bool; var lastCelebration: Date?; var reviewAskedOn: Date?; var supportShownOn: Date? }`
  - `enum TipGate { static let quietAfterCelebration: TimeInterval = 60; static func mayShow(_ scene: TipScene, now: Date, calendar: Calendar) -> Bool }`
  - `enum TipLedger { inAppAddsKey = "tipsInAppAdds", usedQuickAddKey = "tipsUsedQuickAdd", challengeStartedKey = "tipsChallengeStarted"; noteInAppAdd(in:), noteQuickAdd(in:), noteChallengeStarted(in:) (défaut .standard); static func facts(daysOfUse:goalReachedOnce:hasChallenge:in:) -> TipFacts }` — clés locales, jamais synchronisées (TipKit est par appareil).
  - `SupportNudge.shownDayKey = "supportNudgeShownDay"`, `SupportNudge.noteShown(now:in:)`, `SupportNudge.shownDay(in:) -> Date?`
  - `HydrationManager.tipFacts(defaults:) -> TipFacts`

- [ ] **Step 1: Écrire les tests (RED)** — `src/HydroBar/HydroBarTests/TipRulesTests.swift` :

```swift
//
//  TipRulesTests.swift
//  HydroBarTests
//
//  Les astuces au bon moment (spec 2026-12-21 § 3) : seuils exacts,
//  invalidation, porte « écran calme », registre local des prises.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.tips.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private func facts(days: Int = 0, goal: Bool = false, adds: Int = 0, challenge: Bool = false,
                   quickAdd: Bool = false) -> TipFacts {
    TipFacts(daysOfUse: days, goalReachedOnce: goal, inAppAdds: adds, challengeEverStarted: challenge,
             usedQuickAdd: quickAdd)
}

private let calm = TipScene(isCalm: true, plateShown: false, lastCelebration: nil, reviewAskedOn: nil, supportShownOn: nil)

@Suite struct TipRulesTests {
    @Test func widgetTipNeedsTheGoalReachedOnce() {
        #expect(!TipRules.isEligible(.widget, facts: facts()))
        #expect(TipRules.isEligible(.widget, facts: facts(goal: true)))
    }

    @Test func challengesTipNeedsThreeDaysAndNoChallengeEver() {
        #expect(!TipRules.isEligible(.challenges, facts: facts(days: 2)))
        #expect(TipRules.isEligible(.challenges, facts: facts(days: 3)))
        #expect(!TipRules.isEligible(.challenges, facts: facts(days: 30, challenge: true)))
        #expect(TipRules.isSpent(.challenges, facts: facts(challenge: true)))
    }

    @Test func quickAddTipNeedsTenInAppAdds() {
        #expect(!TipRules.isEligible(.quickAdd, facts: facts(adds: 9)))
        #expect(TipRules.isEligible(.quickAdd, facts: facts(adds: 10)))
    }

    @Test func aQuickAddSpendsTheWidgetAndQuickAddTipsOnly() {
        let used = facts(days: 5, goal: true, adds: 20, quickAdd: true)
        #expect(TipRules.isSpent(.widget, facts: used))
        #expect(TipRules.isSpent(.quickAdd, facts: used))
        #expect(!TipRules.isEligible(.widget, facts: used))
        #expect(!TipRules.isEligible(.quickAdd, facts: used))
        #expect(!TipRules.isSpent(.challenges, facts: used))
        #expect(TipRules.isEligible(.challenges, facts: used))
    }

    @Test func gateNeedsACalmScreenWithoutPlate() {
        #expect(TipGate.mayShow(calm, now: t0, calendar: utc))
        var busy = calm
        busy.isCalm = false
        #expect(!TipGate.mayShow(busy, now: t0, calendar: utc))
        var plate = calm
        plate.plateShown = true
        #expect(!TipGate.mayShow(plate, now: t0, calendar: utc))
    }

    @Test func gateWaitsAMinuteAfterTheCelebration() {
        var scene = calm
        scene.lastCelebration = t0.addingTimeInterval(-59)
        #expect(!TipGate.mayShow(scene, now: t0, calendar: utc))
        scene.lastCelebration = t0.addingTimeInterval(-TipGate.quietAfterCelebration)
        #expect(TipGate.mayShow(scene, now: t0, calendar: utc))
    }

    @Test func gateSkipsTheDayOfTheReviewRequestOrTheSupportMention() {
        let today = utc.startOfDay(for: t0).addingTimeInterval(3600)
        let yesterday = today.addingTimeInterval(-86_400)
        var review = calm
        review.reviewAskedOn = today
        #expect(!TipGate.mayShow(review, now: t0, calendar: utc))
        review.reviewAskedOn = yesterday
        #expect(TipGate.mayShow(review, now: t0, calendar: utc))
        var support = calm
        support.supportShownOn = today
        #expect(!TipGate.mayShow(support, now: t0, calendar: utc))
    }

    @Test func ledgerCountsAddsUpToTheThresholdAndKeepsFlags() {
        let defaults = freshDefaults()
        #expect(TipLedger.facts(daysOfUse: 4, goalReachedOnce: true, hasChallenge: false, in: defaults)
                == facts(days: 4, goal: true))
        for _ in 0..<12 { TipLedger.noteInAppAdd(in: defaults) }
        TipLedger.noteQuickAdd(in: defaults)
        TipLedger.noteChallengeStarted(in: defaults)
        let after = TipLedger.facts(daysOfUse: 4, goalReachedOnce: true, hasChallenge: false, in: defaults)
        #expect(after.inAppAdds == TipRules.quickAddMinInAppAdds)
        #expect(after.usedQuickAdd)
        #expect(after.challengeEverStarted)
    }

    @Test func supportMentionDayIsRemembered() {
        let defaults = freshDefaults()
        #expect(SupportNudge.shownDay(in: defaults) == nil)
        SupportNudge.noteShown(now: t0, in: defaults)
        #expect(SupportNudge.shownDay(in: defaults) == t0)
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/TipRulesTests`
Expected: `TEST FAILED` à la compilation (`cannot find 'TipFacts' in scope`).

- [ ] **Step 3: Règles, porte et registre (Core)** — `src/HydroBar/HydroBarCore/TipRules.swift` :

```swift
//
//  TipRules.swift
//  HydroBar
//
//  Les astuces au bon moment de l'iPhone (spec 2026-12-21 § 3), sans TipKit :
//  quand chaque astuce devient utile, quand elle ne l'est plus jamais, et
//  quand l'écran est assez calme pour en montrer une. TipKit (HydroBariOS)
//  ne fait qu'appliquer ces réponses.
//
//  Une prise ne dit pas d'où elle vient : `TipLedger` relève, sur cet
//  appareil, les prises faites dans l'app et l'usage du widget, de la
//  commande ou de Siri (écart 6).
//

import Foundation

/// Un instantané de l'usage, lu par les règles.
struct TipFacts: Equatable {
    /// Jours distincts avec au moins une prise.
    var daysOfUse: Int
    /// L'anneau a été fermé au moins un jour.
    var goalReachedOnce: Bool
    /// Prises ajoutées dans l'app (touches, ajout maintenu), plafonnées au seuil.
    var inAppAdds: Int
    /// Un défi a été commencé un jour.
    var challengeEverStarted: Bool
    /// Une prise est venue du widget, de la commande ou d'un intent (Siri, Raccourcis).
    var usedQuickAdd: Bool
}

enum TipRules {
    enum Kind: CaseIterable {
        /// « Votre progression sur l'écran d'accueil ».
        case widget
        /// « Envie d'un petit défi ? ».
        case challenges
        /// « Sans ouvrir l'app » : Centre de contrôle et Siri.
        case quickAdd
    }

    static let challengesMinDays = 3
    static let quickAddMinInAppAdds = 10

    /// L'astuce est utile maintenant.
    static func isEligible(_ kind: Kind, facts: TipFacts) -> Bool {
        guard !isSpent(kind, facts: facts) else { return false }
        switch kind {
        case .widget: return facts.goalReachedOnce
        case .challenges: return facts.daysOfUse >= challengesMinDays
        case .quickAdd: return facts.inAppAdds >= quickAddMinInAppAdds
        }
    }

    /// L'astuce ne sera plus jamais utile : sa fonction est déjà connue.
    static func isSpent(_ kind: Kind, facts: TipFacts) -> Bool {
        switch kind {
        case .widget, .quickAdd: return facts.usedQuickAdd
        case .challenges: return facts.challengeEverStarted
        }
    }
}

/// Ce qui se passe à l'écran au moment de montrer une astuce.
struct TipScene: Equatable {
    /// Le calme de la demande d'avis (`TodayView.isCalm`).
    var isCalm: Bool
    /// Une plaque ponctuelle ou la note de sécurité est à l'écran.
    var plateShown: Bool
    /// La dernière fête de l'objectif.
    var lastCelebration: Date?
    /// Le jour de la demande d'avis.
    var reviewAskedOn: Date?
    /// Le jour de la mention du pack Soutien.
    var supportShownOn: Date?
}

enum TipGate {
    /// Une astuce n'arrive pas pendant la fête de l'objectif ni juste après.
    static let quietAfterCelebration: TimeInterval = 60

    /// Jamais en même temps qu'autre chose (spec § 3.2, écart 7).
    static func mayShow(_ scene: TipScene, now: Date, calendar: Calendar) -> Bool {
        guard scene.isCalm, !scene.plateShown else { return false }
        if let celebration = scene.lastCelebration, now.timeIntervalSince(celebration) < quietAfterCelebration {
            return false
        }
        let busyDays = [scene.reviewAskedOn, scene.supportShownOn].compactMap { $0 }
        return !busyDays.contains { calendar.isDate($0, inSameDayAs: now) }
    }
}

/// Relevés locaux pour les astuces : jamais synchronisés (TipKit est propre à
/// chaque appareil).
enum TipLedger {
    static let inAppAddsKey = "tipsInAppAdds"
    static let usedQuickAddKey = "tipsUsedQuickAdd"
    static let challengeStartedKey = "tipsChallengeStarted"

    /// Une prise faite dans l'app. Le compte s'arrête au seuil : au-delà, il ne sert plus.
    static func noteInAppAdd(in defaults: UserDefaults = .standard) {
        let count = defaults.integer(forKey: inAppAddsKey)
        guard count < TipRules.quickAddMinInAppAdds else { return }
        defaults.set(count + 1, forKey: inAppAddsKey)
    }

    /// Une prise venue du widget, de la commande ou d'un intent.
    static func noteQuickAdd(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: usedQuickAddKey) else { return }
        defaults.set(true, forKey: usedQuickAddKey)
    }

    /// Un défi commencé : l'abandon efface le défi actif, pas ce drapeau.
    static func noteChallengeStarted(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: challengeStartedKey) else { return }
        defaults.set(true, forKey: challengeStartedKey)
    }

    /// - Parameter hasChallenge: un défi actif ou un historique non vide.
    static func facts(daysOfUse: Int, goalReachedOnce: Bool, hasChallenge: Bool,
                      in defaults: UserDefaults = .standard) -> TipFacts {
        TipFacts(daysOfUse: daysOfUse,
                 goalReachedOnce: goalReachedOnce,
                 inAppAdds: defaults.integer(forKey: inAppAddsKey),
                 challengeEverStarted: hasChallenge || defaults.bool(forKey: challengeStartedKey),
                 usedQuickAdd: defaults.bool(forKey: usedQuickAddKey))
    }
}
```

- [ ] **Step 4: Jour de la mention Soutien** — dans `src/HydroBar/HydroBarCore/SupportPack.swift`, dans `enum SupportNudge`, après `static let threshold = 7` :

```swift
    /// Le jour où la mention s'est affichée : pas d'astuce ce jour-là (spec
    /// 2026-12-21 § 3.2, écart 8). Local.
    static let shownDayKey = "supportNudgeShownDay"

    static func noteShown(now: Date = Date(), in defaults: UserDefaults = .standard) {
        defaults.set(now.timeIntervalSince1970, forKey: shownDayKey)
    }

    static func shownDay(in defaults: UserDefaults = .standard) -> Date? {
        let stamp = defaults.double(forKey: shownDayKey)
        return stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
    }
```

- [ ] **Step 5: L'instantané côté manager** — `src/HydroBar/HydroBarShared/HydrationManager+Tips.swift` :

```swift
//
//  HydrationManager+Tips.swift
//  HydroBar
//
//  L'instantané lu par les règles des astuces (TipRules, spec 2026-12-21 § 3.1).
//

import Foundation

extension HydrationManager {
    func tipFacts(defaults: UserDefaults = .standard) -> TipFacts {
        TipLedger.facts(daysOfUse: daysWithIntake,
                        goalReachedOnce: Milestones.hasClosedRing(entries: historyEntries, todayAmountMl: currentMl,
                                                                  todayGoalMl: targetMl),
                        hasChallenge: activeChallenge != nil || !challengeHistory.isEmpty,
                        in: defaults)
    }
}
```

- [ ] **Step 6: Les relevés**

`src/HydroBar/HydroBarShared/HydrationManager.swift`, dans `applyPendingWidgetDrinks()`, juste après `guard let latestTap else { return false }` :

```swift
        #if os(iOS)
        // Widget ou Centre de contrôle : les astuces correspondantes n'ont plus lieu d'être.
        TipLedger.noteQuickAdd()
        #endif
```

`src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift`, dans `startChallenge(_:now:)`, après la ligne `UserDefaults.standard.set(ActiveChallenge(…).encoded(), forKey: ActiveChallenge.key)` :

```swift
        // Lu par l'astuce Défis de l'iPhone : un abandon n'efface pas ce souvenir.
        TipLedger.noteChallengeStarted()
```

`src/HydroBar/HydroBarIntents/HydroBarIntents.swift`, dans `LogWaterIntent.perform()` et dans `LogPresetIntent.perform()`, dans le bloc `#if os(iOS)` existant, avant `manager.flushPendingWrites()` :

```swift
        TipLedger.noteQuickAdd()
```

`src/HydroBar/HydroBariOS/TodayView.swift`, `didAdd(_:)` devient :

```swift
    /// Un ajout fait ici : la plaque « Annuler », le versement haptique et le compte des astuces.
    private func didAdd(_ event: IntakeEvent) {
        addUndo.offer(event, manager: manager)
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
        TipLedger.noteInAppAdd()
    }
```

`src/HydroBar/HydroBariOS/TodayView+Invitations.swift`, dans `invitationPlates`, après `.id(Self.supportAnchor)` :

```swift
                // Pas d'astuce le jour de la mention (spec 2026-12-21 § 3.2).
                .onAppear { SupportNudge.noteShown() }
```

- [ ] **Step 7: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/TipRulesTests`, IOS, GARDES, `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarCore/TipRules.swift src/HydroBar/HydroBarCore/SupportPack.swift src/HydroBar/HydroBarShared/HydrationManager+Tips.swift src/HydroBar/HydroBarIntents/HydroBarIntents.swift src/HydroBar/HydroBarTests/TipRulesTests.swift`
Expected: `TEST SUCCEEDED`, `BUILD SUCCEEDED`, gardes OK, swiftlint sans nouvel avertissement. `wc -l src/HydroBar/HydroBariOS/TodayView.swift` ≤ 575.

- [ ] **Step 8: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `passedTests` = base + 36.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarCore/TipRules.swift src/HydroBar/HydroBarCore/SupportPack.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Tips.swift src/HydroBar/HydroBarShared/HydrationManager.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift src/HydroBar/HydroBarIntents/HydroBarIntents.swift \
  src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/TodayView+Invitations.swift \
  src/HydroBar/HydroBarTests/TipRulesTests.swift
git commit -m "$(cat <<'EOF'
Astuces : règles pures, porte « écran calme » et relevés des prises

TipRules (widget : objectif atteint ; défis : 3 jours, aucun défi ; Siri et
Centre de contrôle : 10 prises dans l'app), TipGate (calme, sans plaque,
60 s après la fête, ni le jour de l'avis ni celui de la mention Soutien) et
TipLedger, registre local nourri par le widget, les intents et les touches.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 8: Astuces TipKit sur Aujourd'hui (iPhone)

**Files:**
- Create: `src/HydroBar/HydroBarUI/TipText.swift`
- Create: `src/HydroBar/HydroBariOS/TodayTips.swift` (trois `Tip`, configuration, `TodayTipSlot`)
- Create: `src/HydroBar/HydroBariOS/TodayView+Tips.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (une ligne dans la vitre)
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (`TodayTips.configure()` dans `init`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (6 clés)
- Test: `src/HydroBar/HydroBarTests/TipTextTests.swift`

**Interfaces:**
- Consumes: `TipRules`, `TipScene`, `TipGate`, `HydrationManager.tipFacts()` (tâche 7), `SupportNudge.shownDay(in:)`, `ReviewPrompt.lastRecord(in:)`, `ChallengeChooserSheet` (tâche 6), `AlsoPageText.seeChallenges`/`.siriAddWater` (tâche 4), `ChallengeText.name(_:)`, `TodayView.shownPlate`, `manager.safetyNote`.
- Produces:
  - `enum TipText` (HydroBarUI) : `widgetTitle`, `widgetMessage`, `challengesTitle`, `challengesMessage`, `quickAddTitle`, `quickAddMessage`.
  - `struct WidgetTip: Tip`, `struct ChallengesTip: Tip` (`static let openChallengesAction = "openChallenges"`), `struct QuickAddTip: Tip`, chacune avec `@Parameter static var isEligible: Bool`.
  - `enum TodayTips { static func configure(); static var showsAllForTesting: Bool; static func apply(_ facts: TipFacts) }`.
  - `struct TodayTipSlot: View` (`manager`, `isCalm`, `plateShown`, `celebration`) et `TodayView.tipSlot(isCalm:celebration:)`.

- [ ] **Step 1: Écrire les tests (RED)** — `src/HydroBar/HydroBarTests/TipTextTests.swift` :

```swift
//
//  TipTextTests.swift
//  HydroBarTests
//
//  Les textes des astuces (spec 2026-12-21 § 3.1) : traduits, typographie
//  française, et noms tirés du catalogue plutôt que recopiés.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct TipTextTests {
    static let keys = [
        "Your Progress on the Home Screen", "Touch and hold the wallpaper, then tap Edit.",
        "Fancy a Small Challenge?", "For example “%1$@” or “%2$@”. One week, at your own pace.",
        "Without Opening the App", "Add a glass from Control Center, or say to Siri: “%@”.",
    ]

    @Test func messagesCiteTheCatalog() {
        #expect(TipText.challengesMessage.contains(ChallengeText.name(.noSoda)))
        #expect(TipText.challengesMessage.contains(ChallengeText.name(.wakeGlass)))
        #expect(TipText.quickAddMessage.contains(AlsoPageText.siriAddWater))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func tipStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST avec `-only-testing:HydroBarTests/TipTextTests`
Expected: `TEST FAILED` à la compilation (`cannot find 'TipText' in scope`).

- [ ] **Step 3: Les textes (HydroBarUI)** — `src/HydroBar/HydroBarUI/TipText.swift` :

```swift
//
//  TipText.swift
//  HydroBar
//
//  Les textes des trois astuces d'Aujourd'hui (spec 2026-12-21 § 3.1). Hors
//  de TipKit pour être testés depuis l'app Mac.
//

import Foundation

enum TipText {
    static var widgetTitle: String {
        String(localized: "Your Progress on the Home Screen", comment: "Tip title: suggests adding the HydroBar widget")
    }

    static var widgetMessage: String {
        String(localized: "Touch and hold the wallpaper, then tap Edit.", comment: "Tip message: how to add a widget on iPhone")
    }

    static var challengesTitle: String {
        String(localized: "Fancy a Small Challenge?", comment: "Tip title: suggests trying a challenge")
    }

    static var challengesMessage: String {
        String(format: String(localized: "For example “%1$@” or “%2$@”. One week, at your own pace.",
                              comment: "Tip message: two challenge names given as examples"),
               ChallengeText.name(.noSoda), ChallengeText.name(.wakeGlass))
    }

    static var quickAddTitle: String {
        String(localized: "Without Opening the App", comment: "Tip title: quick ways to add a glass")
    }

    static var quickAddMessage: String {
        String(format: String(localized: "Add a glass from Control Center, or say to Siri: “%@”.",
                              comment: "Tip message: %@ is the Siri phrase"),
               AlsoPageText.siriAddWater)
    }
}
```

- [ ] **Step 4: Chaînes des astuces**

```bash
mkdir -p build/strings
cat > build/strings/tips.json <<'EOF'
[
  {"key": "Your Progress on the Home Screen", "comment": "Tip title: suggests adding the HydroBar widget",
   "de": "Dein Fortschritt auf dem Home-Bildschirm", "es": "Tu progreso en la pantalla de inicio",
   "fr": "Votre progression sur l'écran d'accueil", "it": "I tuoi progressi nella schermata Home",
   "ja": "ホーム画面で進み具合を確認", "nl": "Je voortgang op het beginscherm", "pt": "Seu progresso na Tela de Início",
   "zh-Hans": "在主屏幕上查看进度"},
  {"key": "Touch and hold the wallpaper, then tap Edit.", "comment": "Tip message: how to add a widget on iPhone",
   "de": "Lege den Finger auf den Hintergrund und tippe dann auf „Bearbeiten“.",
   "es": "Mantén pulsado el fondo de pantalla y toca Editar.",
   "fr": "Touchez longuement le fond d'écran, puis touchez Modifier.",
   "it": "Tocca e tieni premuto lo sfondo, poi tocca Modifica.", "ja": "壁紙を長押しして、「編集」をタップします。",
   "nl": "Houd je vinger op de achtergrond en tik op ‘Wijzig’.",
   "pt": "Toque e mantenha pressionado o papel de parede e toque em Editar.", "zh-Hans": "按住墙纸，然后轻点“编辑”。"},
  {"key": "Fancy a Small Challenge?", "comment": "Tip title: suggests trying a challenge",
   "de": "Lust auf eine kleine Challenge?", "es": "¿Te apetece un pequeño reto?", "fr": "Envie d'un petit défi ?",
   "it": "Ti va una piccola sfida?", "ja": "小さなチャレンジはいかが？", "nl": "Zin in een kleine uitdaging?",
   "pt": "Que tal um pequeno desafio?", "zh-Hans": "来个小挑战吧？"},
  {"key": "For example “%1$@” or “%2$@”. One week, at your own pace.",
   "comment": "Tip message: two challenge names given as examples",
   "de": "Zum Beispiel „%1$@“ oder „%2$@“. Eine Woche, in deinem Tempo.",
   "es": "Por ejemplo, «%1$@» o «%2$@». Una semana, a tu ritmo.",
   "fr": "Par exemple « %1$@ » ou « %2$@ ». Une semaine, à votre rythme.",
   "it": "Per esempio «%1$@» o «%2$@». Una settimana, al tuo ritmo.",
   "ja": "たとえば「%1$@」や「%2$@」。1週間、自分のペースで。",
   "nl": "Bijvoorbeeld ‘%1$@’ of ‘%2$@’. Een week, in je eigen tempo.",
   "pt": "Por exemplo, “%1$@” ou “%2$@”. Uma semana, no seu ritmo.",
   "zh-Hans": "例如“%1$@”或“%2$@”。为期一周，按你的节奏来。"},
  {"key": "Without Opening the App", "comment": "Tip title: quick ways to add a glass",
   "de": "Ohne die App zu öffnen", "es": "Sin abrir la app", "fr": "Sans ouvrir l'app", "it": "Senza aprire l'app",
   "ja": "アプリを開かずに", "nl": "Zonder de app te openen", "pt": "Sem abrir o app", "zh-Hans": "无需打开 App"},
  {"key": "Add a glass from Control Center, or say to Siri: “%@”.", "comment": "Tip message: %@ is the Siri phrase",
   "de": "Füge ein Glas über das Kontrollzentrum hinzu oder sag zu Siri: „%@“.",
   "es": "Añade un vaso desde el Centro de control o dile a Siri: «%@».",
   "fr": "Ajoutez un verre depuis le Centre de contrôle, ou dites à Siri : « %@ ».",
   "it": "Aggiungi un bicchiere dal Centro di Controllo o di' a Siri: «%@».",
   "ja": "コントロールセンターから1杯追加するか、Siriに「%@」と話しかけます。",
   "nl": "Voeg een glas toe via het bedieningspaneel of zeg tegen Siri: ‘%@’.",
   "pt": "Adicione um copo pela Central de Controle ou diga à Siri: “%@”.",
   "zh-Hans": "从控制中心添加一杯，或对 Siri 说：“%@”。"}
]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/tips.json
```

Expected: `✓ 6 clé(s)`.

- [ ] **Step 5: TipKit (iPhone)** — `src/HydroBar/HydroBariOS/TodayTips.swift` :

```swift
//
//  TodayTips.swift
//  HydroBariOS
//
//  Les trois astuces d'Aujourd'hui (spec 2026-12-21 § 3) : au plus une par
//  jour (`displayFrequency(.daily)`), une seule à la fois (`TipGroup`), sous
//  l'anneau, jamais en même temps qu'autre chose (`TipGate`). Les règles
//  vivent dans Core (`TipRules`) ; ici, TipKit les applique : chaque astuce
//  devient possible par son `@Parameter`, et s'invalide pour de bon quand sa
//  fonction est connue. × l'invalide aussi (TipKit, `.tipClosed`).
//
//  Debug : `-HBTips show` montre les trois ensemble, hors porte ;
//  `-HBTips reset` efface la mémoire de TipKit au lancement.
//

import SwiftUI
import TipKit

struct WidgetTip: Tip {
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.widgetTitle) }
    var message: Text? { Text(verbatim: TipText.widgetMessage) }
    var image: Image? { Image(systemName: "apps.iphone") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
}

struct ChallengesTip: Tip {
    static let openChallengesAction = "openChallenges"
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.challengesTitle) }
    var message: Text? { Text(verbatim: TipText.challengesMessage) }
    var image: Image? { Image(systemName: "flag.checkered") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
    var actions: [Action] { Action(id: Self.openChallengesAction, title: AlsoPageText.seeChallenges) }
}

struct QuickAddTip: Tip {
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.quickAddTitle) }
    var message: Text? { Text(verbatim: TipText.quickAddMessage) }
    var image: Image? { Image(systemName: "switch.2") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
}

enum TodayTips {
    /// Au lancement, avant tout rendu (`HydroBariOSApp.init`).
    static func configure() {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "HBTips") {
        case "show": Tips.showAllTipsForTesting()
        case "reset": try? Tips.resetDatastore()
        default: break
        }
        #endif
        try? Tips.configure([.displayFrequency(.daily)])
    }

    /// `-HBTips show` : les trois astuces ensemble, pour la recette.
    static var showsAllForTesting: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBTips") == "show"
        #else
        false
        #endif
    }

    /// Applique les règles de Core à TipKit.
    static func apply(_ facts: TipFacts) {
        WidgetTip.isEligible = TipRules.isEligible(.widget, facts: facts)
        ChallengesTip.isEligible = TipRules.isEligible(.challenges, facts: facts)
        QuickAddTip.isEligible = TipRules.isEligible(.quickAdd, facts: facts)
        if TipRules.isSpent(.widget, facts: facts) { WidgetTip().invalidate(reason: .actionPerformed) }
        if TipRules.isSpent(.challenges, facts: facts) { ChallengesTip().invalidate(reason: .actionPerformed) }
        if TipRules.isSpent(.quickAdd, facts: facts) { QuickAddTip().invalidate(reason: .actionPerformed) }
    }
}

/// L'emplacement de l'astuce sous l'anneau.
struct TodayTipSlot: View {
    @ObservedObject var manager: HydrationManager
    /// `TodayView.isCalm` : ni feuille, ni Modifier, ni ajout maintenu, ni « Annuler », ni médaillon.
    let isCalm: Bool
    /// Une plaque ponctuelle ou la note de sécurité est à l'écran.
    let plateShown: Bool
    /// `shownBurstID` d'Aujourd'hui : change à chaque fête de l'objectif.
    let celebration: Int

    @State private var group = TipGroup(.firstAvailable) {
        WidgetTip()
        ChallengesTip()
        QuickAddTip()
    }
    @State private var lastCelebration: Date?
    @State private var showsChooser = false

    var body: some View {
        content
            .onChange(of: celebration) { lastCelebration = .now }
            // La porte se rouvre seule une minute après la fête.
            .task(id: lastCelebration) {
                guard lastCelebration != nil else { return }
                try? await Task.sleep(for: .seconds(TipGate.quietAfterCelebration))
                if !Task.isCancelled { lastCelebration = nil }
            }
            // Après chaque prise et chaque défi commencé ou abandonné.
            .task(id: "\(manager.currentMl)/\(manager.activeChallenge?.id.rawValue ?? "-")") {
                TodayTips.apply(manager.tipFacts())
            }
            .sheet(isPresented: $showsChooser) { ChallengeChooserSheet(manager: manager) }
    }

    @ViewBuilder
    private var content: some View {
        if TodayTips.showsAllForTesting {
            VStack(spacing: 10) {
                tipView(WidgetTip())
                tipView(ChallengesTip())
                tipView(QuickAddTip())
            }
        } else if mayShow, let tip = group.currentTip {
            tipView(tip)
        }
    }

    private var mayShow: Bool {
        let scene = TipScene(isCalm: isCalm, plateShown: plateShown, lastCelebration: lastCelebration,
                             reviewAskedOn: ReviewPrompt.lastRecord(in: .standard)?.date,
                             supportShownOn: SupportNudge.shownDay())
        return TipGate.mayShow(scene, now: .now, calendar: .current)
    }

    private func tipView(_ tip: any Tip) -> some View {
        TipView(tip) { action in
            guard action.id == ChallengesTip.openChallengesAction else { return }
            // La liste vue, l'astuce a fait son travail.
            ChallengesTip().invalidate(reason: .actionPerformed)
            showsChooser = true
        }
        .tipBackground(Brand.inset)
    }
}
```

- [ ] **Step 6: Brancher** — `src/HydroBar/HydroBariOS/TodayView+Tips.swift` :

```swift
//
//  TodayView+Tips.swift
//  HydroBariOS
//
//  L'astuce du moment sous l'anneau (spec 2026-12-21 § 3.2), à part pour
//  garder le corps de `TodayView` sous la limite de longueur du lint.
//

import SwiftUI

extension TodayView {
    /// `isCalm` et `celebration` (`shownBurstID`) sont privés à TodayView.swift : passés par l'appelant.
    func tipSlot(isCalm: Bool, celebration: Int) -> some View {
        TodayTipSlot(manager: manager, isCalm: isCalm,
                     plateShown: shownPlate != nil || manager.safetyNote != nil,
                     celebration: celebration)
    }
}
```

Dans `src/HydroBar/HydroBariOS/TodayView.swift`, dans `pane`, remplacer :

```swift
                        } else {
                            let layout = currentLayout
```

par :

```swift
                        } else {
                            tipSlot(isCalm: isCalm, celebration: shownBurstID)
                            let layout = currentLayout
```

Dans `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, `init()` devient :

```swift
    init() {
        BrandFonts.register()
        Self.applyDebugUsageReasonReset()
        Self.applyDebugSupportNudgeReset()
        // Avant tout rendu : TipKit doit être configuré avant la première astuce.
        TodayTips.configure()
    }
```

- [ ] **Step 7: Vérifier le vert**

Run: TEST avec `-only-testing:HydroBarTests/TipTextTests`, IOS, GARDES (TipKit absent de Core), `swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml src/HydroBar/HydroBarUI/TipText.swift src/HydroBar/HydroBarTests/TipTextTests.swift`, `wc -l src/HydroBar/HydroBariOS/TodayView.swift`
Expected: `TEST SUCCEEDED`, `BUILD SUCCEEDED`, gardes OK, swiftlint muet, TodayView ≤ 576 lignes.

- [ ] **Step 8: Contrôle visuel** — SIM, puis :

```bash
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBScreen today -HBTips show -hasCompletedOnboarding YES -usageReasonAsked YES && sleep 5
xcrun simctl io $DEV screenshot build/shot-tips-fr.png
xcrun simctl launch --terminate-running-process $DEV com.adxcool.HydroBar -HBScreen today -HBTips show -hasCompletedOnboarding YES -usageReasonAsked YES -AppleLanguages "(en)" -AppleLocale en_US && sleep 5
xcrun simctl io $DEV screenshot build/shot-tips-en.png
```

Expected : sous l'anneau, les trois astuces (titre, message, symbole, ×) sur fond `Brand.inset` ; l'astuce Défis a « Voir les défis » ; textes français puis anglais ; « Sans soda » et la phrase Siri en toutes lettres.

- [ ] **Step 9: Suite complète et commit**

Run: TEST puis COMPTE — Expected : `passedTests` = base + 38.

```bash
git branch --show-current   # aedhx/ios-integration
git add src/HydroBar/HydroBarUI/TipText.swift src/HydroBar/HydroBariOS/TodayTips.swift \
  src/HydroBar/HydroBariOS/TodayView+Tips.swift src/HydroBar/HydroBariOS/TodayView.swift \
  src/HydroBar/HydroBariOS/HydroBariOSApp.swift src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/TipTextTests.swift
git commit -m "$(cat <<'EOF'
Astuces TipKit sur Aujourd'hui : widget, défis, Centre de contrôle et Siri

Une astuce à la fois sous l'anneau, au plus une par jour, jamais avec une
plaque, une feuille, la fête ou le jour de l'avis et de la mention Soutien.
L'astuce Défis ouvre le choix des défis. -HBTips show|reset pour la recette.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 9: Recette § 17, arguments de débogage et vérification finale

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md` (§ 17 avant « Arguments de lancement de débogage » ; ligne `-HBOnboardingStep` ; ajout `-HBTips`)

**Interfaces:**
- Consumes: tout ce qui précède. Produces: la recette d'Antoine.

- [ ] **Step 1: Ajouter § 17** — dans `docs/TESTFLIGHT_IOS.md`, juste avant `## Arguments de lancement de débogage` :

```markdown
## 17. Accueil « Et aussi », astuces et correctifs de fusion (spec 2026-12-21)

**Correctifs de fusion**

1. Plaque « Qu'est-ce qui vous amène ? » (`-HBResetUsageReason YES -hasCompletedOnboarding YES -HBTodayAnchor reason`) :
   icône, titre, « Un toucher suffit… », cinq choix pleine largeur, ✕, au style de carte choisi
   (Réglages › Apparence). Un choix l'enregistre ; ✕ ou un balayage vers la gauche l'écartent
   pour de bon (comme « Plus tard ») ; VoiceOver lit « Plus tard » sur ✕.
2. Plaque Soutien (`-HBSupportNudge YES -usageReasonAsked YES -HBTodayAnchor support`) :
   « 7 jours avec HydroBar », phrase, « Découvrir » (ouvre Soutenir HydroBar) et ✕ ; les deux,
   comme le balayage, l'écartent pour de bon.
3. Une seule plaque à la fois, toujours dans l'ordre : bonus d'objectif, raison, suggestion de
   touche, Soutien.
4. Série synchronisée (iPhone et Mac, même compte iCloud) : déclarer une pause sur l'iPhone →
   elle apparaît sur le Mac après synchro ; « Reprendre » sur un appareil → la pause se
   raccourcit ou disparaît sur l'autre (elle ne revient pas). Un médaillon fêté sur un appareil
   ne se rejoue pas sur l'autre.
5. Haptique : un jour où la même prise valide le jour du défi et débloque un jalon (par exemple
   le premier anneau fermé, défi en cours) → le médaillon s'ouvre, aucune double tape ; elle se
   sent environ 0,6 s après sa fermeture. Sans jalon, la double tape suit le versement comme avant.

**Page « Et aussi »**

6. iPhone (`-HBScreen onboarding`) : 5 étapes ; l'étape des rappels dit « Étape 4 sur 5 » et
   « Suivant » ; la page « Et aussi » porte « Terminé ». `-HBOnboardingStep 5` ouvre directement
   la page. Aucun réglage n'est écrit par la page (Retour puis Terminé : rien ne change).
7. Très grand texte (Réglages › Accessibilité › Affichage et taille du texte › Police plus grande,
   au maximum) : les cartes défilent, le pied de page reste en place, rien n'est tronqué.
8. « Envoyer le lien » ouvre la feuille de partage avec `https://apps.apple.com/app/id6822246305`.
9. « Voir les défis » : l'anneau s'envole, l'accueil se ferme, la feuille Défis s'ouvre ; aucun
   défi n'est lancé ; « Terminé » la ferme.
10. Synchro : `-HBSync off` → la carte « L'autre appareil » ne parle plus de synchro ; sans
    compte iCloud (ou `-HBSyncState noaccount`) → « Connectez-vous à iCloud dans Réglages pour
    synchroniser. »
11. Mac (premier lancement, ou `-HBOnboardingStep 5` sur un build Debug avec l'accueil affiché) :
    la page tient dans la fenêtre 440 × 400 (zone défilante) ; le code QR, scanné avec l'appareil
    photo de l'iPhone, ouvre la fiche App Store ; « Ouvrir dans l'App Store » aussi. VoiceOver
    ignore le code QR.
12. Siri en français : « Dis Siri, ajoute de l'eau dans HydroBar » ajoute un verre (phrase
    traduite, `AppShortcuts.xcstrings`) ; idem en anglais avec « Add water in HydroBar ».

**Astuces (iPhone)**

13. `-HBTips show` : les trois astuces sous l'anneau, en français puis en anglais
    (`-AppleLanguages "(en)"`) ; « Voir les défis » ouvre la feuille Défis.
14. Sans argument, après `-HBTips reset` une fois : au plus une astuce par jour ; jamais avec une
    plaque, une feuille, le mode Modifier, la capsule « Annuler », le médaillon, ni dans la minute
    qui suit la fête de l'objectif ; jamais le jour de la demande d'avis ou de la mention Soutien.
15. × ferme une astuce pour de bon (vérifier sans `-HBTips show`, qui remontre les astuces fermées).
16. Ajouter un verre depuis le widget, le Centre de contrôle ou Siri → les astuces Widget et
    « Sans ouvrir l'app » ne reviennent plus ; commencer un défi → l'astuce Défis ne revient plus.
```

- [ ] **Step 2: Arguments de débogage** — dans la même page, remplacer la ligne :

```markdown
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (1 à 4) ;
```

par :

```markdown
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (1 à 5, 5 = « Et aussi » ; iPhone et Mac) ;
- `-HBTips show|reset` : `show` affiche les trois astuces d'Aujourd'hui ensemble, hors règles et
  hors fréquence (TipKit remontre alors aussi les astuces fermées) ; `reset` efface la mémoire de
  TipKit au lancement (astuces vues, fermées, fréquence) ;
```

- [ ] **Step 3: Vérification finale**

Run, dans l'ordre : TEST, COMPTE, IOS, GARDES, puis

```bash
swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml \
  src/HydroBar/HydroBarCore/ChallengeHapticQueue.swift src/HydroBar/HydroBarCore/OnboardingStep.swift \
  src/HydroBar/HydroBarCore/AlsoPage.swift src/HydroBar/HydroBarCore/TipRules.swift \
  src/HydroBar/HydroBarCore/SyncedSettings.swift src/HydroBar/HydroBarCore/SyncMerge.swift \
  src/HydroBar/HydroBarUI/AlsoPageText.swift src/HydroBar/HydroBarUI/TipText.swift \
  src/HydroBar/HydroBarUI/OnboardingView.swift src/HydroBar/HydroBarUI/OnboardingAlsoStep+iOS.swift \
  src/HydroBar/HydroBar/QRCode.swift src/HydroBar/HydroBar/OnboardingAlsoStepMac.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Tips.swift src/HydroBar/HydroBarIntents/HydroBarIntents.swift
grep -rn "import TipKit\|import CoreImage" src/HydroBar/HydroBarCore src/HydroBar/HydroBarUI src/HydroBar/HydroBarShared
wc -l src/HydroBar/HydroBariOS/TodayView.swift
git status --short
```

Expected: `TEST SUCCEEDED` ; `failedTests : 0`, `passedTests` = base + 38 (900 si la base est 862) ; `BUILD SUCCEEDED` ; gardes OK ; swiftlint muet ; le `grep` ne rend rien (TipKit dans HydroBariOS, Core Image dans HydroBar) ; TodayView ≤ 576 lignes ; `git status` ne montre que `docs/TESTFLIGHT_IOS.md` (et rien sous `build/`).

- [ ] **Step 4: Commit**

```bash
git branch --show-current   # aedhx/ios-integration
git add docs/TESTFLIGHT_IOS.md
git commit -m "$(cat <<'EOF'
Recette : § 17 accueil « Et aussi », astuces et correctifs de fusion

Seize points à vérifier sur iPhone et Mac, -HBOnboardingStep 1…5 sur les
deux plateformes et -HBTips show|reset.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Couverture de la spec

| Spec | Tâche |
|---|---|
| § 1 Hors champ (pas de Soutien dans l'accueil, pas d'astuces Mac) | 4, 5 (« Gratuit, sans abonnement. » seulement), 8 (TipKit iPhone seul) |
| § 2.1 Place, 5 étapes, « Suivant » aux rappels, `-HBOnboardingStep 5`, rien n'est écrit | 4 (`OnboardingStep`), 5 |
| § 2.2 Contenu, défi du catalogue, phrase Siri déclarée, Mac « Partout » vérifié, lien unique, QR, synchro | 4, 5 (écarts 2–5, 12) |
| § 2.3 « Voir les défis » | 5 (bouton, envol), 6 (feuille, écart 1) |
| § 2.4 Mise en page iPhone et Mac | 5 |
| § 3.1 Règles pures dans Core | 7 |
| § 3.2 Affichage, fréquence, calme, invalidation, `-HBTips` | 7 (porte), 8 (TipKit, écarts 7–10) |
| § 4 Tests | 4, 5, 7, 8 ; gardes à chaque tâche |
| § 5 Recette | 9 |
| § 7 a, b, c Correctifs de fusion | 1, 2, 3 |
