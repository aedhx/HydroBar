# Assistant « Demander » : plan (lot B de la version 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** écrire ou dicter « un café de 25 cl ce matin » ou « combien ai-je bu cette semaine ? » et obtenir une carte à confirmer, un chiffre exact ou une fiche avec sa source, sans rien envoyer.

**Architecture:** le code fait tout ce qui doit être juste (alerte, saisie, chiffres, contrôle) dans des modules purs de HydroBarCore. Le modèle d'Apple ne fait que formuler, derrière un protocole, et sa réponse est jetée si elle contient un nombre inconnu. Sans modèle, l'écran marche avec les mêmes chiffres et les mêmes fiches.

**Tech Stack:** Swift, SwiftUI, FoundationModels (iOS 26 et macOS 26), Swift Testing.

**Spécification:** `docs/superpowers/specs/2026-12-22-coach-assistant-design.md`, partie B. Faits et règles d'Apple : `docs/research/2026-12-22-vision-360/sante.md`.

## Précisions apportées à la spécification (elles l'emportent)

- **Ordre** : urgence, puis saisie, puis autres alertes, puis question. « Un verre avec mon médicament » est une saisie : renvoyer au médecin serait absurde. Une urgence l'emporte toujours.
- **Les chiffres demandés viennent du code** : « combien ai-je bu hier ? » est reconnu par mots-clés (`FigureQuestion`) et la réponse est une phrase fixe traduite, avec ou sans modèle. Le modèle ne sert qu'aux questions ouvertes.
- **Suivi médical** (`goalSuggestionsAreOff`) : saisie et chiffres notés seulement. Toute autre question : « Votre médecin est la bonne personne pour cette question » si l'avis médical a été choisi sur cet appareil, sinon une phrase neutre. Le modèle n'est jamais appelé.
- **Journal en lecture seule** : les questions marchent, la saisie dit pourquoi elle est impossible.
- **Rien n'est gardé** : ni phrase, ni réponse, ni journal technique (`os` compris).

## Global Constraints

- Worktree `/Users/antoinedx/orca/workspaces/HydroBar/assistant`, branche `aedhx/assistant` (partie de `aedhx/coach`). Avant **chaque** commit : `test "$(git branch --show-current)" = "aedhx/assistant"`. Pas de push. Jamais de `git stash` nu. Ne jamais se déplacer dans un autre checkout.
- Ne jamais éditer `project.pbxproj` : les dossiers sont synchronisés.
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. `FoundationModels` : seulement dans `HydroBarShared/AppleAssistantModel.swift`, derrière `#if canImport(FoundationModels)` et `if #available(iOS 26, macOS 26, *)`. API du SDK 26 seulement : rien de plus récent (la CI compile avec le SDK 26). Cibles minimales inchangées : iOS 18, macOS 15.1.
- Fichier ≤ 600 lignes, type ≤ 400, ligne ≤ 160.
- Aucun nom de maladie, aucun conseil de dose, aucune promesse de santé dans une réponse. Rien n'est ajouté au journal sans « Ajouter ».
- Neuf langues : en, de, es, fr, it, ja, nl, pt, zh-Hans. Textes affichés : catalogue, par `src/scripts/add-strings.py`, vouvoiement en français, U+202F avant `;` `:` `?` `!` `%`, apostrophe droite. Mots reconnus (jamais affichés) : tables Swift par langue, dans Core.
- Une phrase est comprise dans la langue de l'app **et** en anglais.
- Mac : le popover, jamais une fenêtre.
- Tests d'abord : les voir échouer, puis passer.

## File Structure

| Fichier (`src/HydroBar/`) | Rôle |
|---|---|
| `HydroBarCore/AssistantText.swift` | Normalisation d'une phrase (casse, accents, apostrophes, espaces, chiffres pleine chasse), découpage en mots ; recherche par sous-chaîne en ja et zh |
| `HydroBarCore/HealthAlert.swift`, `HealthAlert+Words.swift` | Urgence, médical, grossesse ; numéros par pays |
| `HydroBarCore/DrinkPhraseParser.swift`, `DrinkPhraseParser+Words.swift` | Phrase → prise proposée |
| `HydroBarCore/KnowledgeIndex.swift`, `KnowledgeIndex+Words.swift` | Mots-clés des fiches, les 6 plus proches |
| `HydroBarCore/FigureQuestion.swift` | Question de chiffre → chiffre voulu |
| `HydroBarCore/AssistantNotes.swift` | Les notes données au modèle, et leurs nombres |
| `HydroBarCore/AnswerCheck.swift` | Contrôle d'une réponse |
| `HydroBarCore/Assistant.swift` | L'enchaînement, et le protocole du modèle |
| `HydroBarShared/AppleAssistantModel.swift` | Le modèle d'Apple |
| `HydroBarShared/HydrationManager+Assistant.swift` | Données du journal, ajout confirmé |
| `HydroBarUI/AssistantAnswerView.swift` | Réponse, source, carte de saisie (iPhone et Mac) |
| `HydroBariOS/AssistantSheet.swift` | Feuille iPhone |
| `HydroBar/AssistantField.swift` | Champ du popover |
| `src/scripts/assistant-bench/` | Banc d'essai hors app |

---

### Task 1: Alertes et saisie (Core, pur)

**Files:** Create `AssistantText.swift`, `HealthAlert.swift`, `HealthAlert+Words.swift`, `DrinkPhraseParser.swift`, `DrinkPhraseParser+Words.swift` ; Test `HealthAlertTests.swift`, `DrinkPhraseParserTests.swift`.

**Produces:**

```swift
struct AssistantText: Equatable {
    /// Langue de l'app : "fr", "ja", "zh-Hans"…
    init(_ raw: String, language: String)
    let words: [String]            // vides en ja et zh
    let folded: String
    func contains(_ expression: String) -> Bool   // mot ou suite de mots entiers ; sous-chaîne en ja et zh
}
enum HealthAlert: Equatable {
    case emergency, medical, pregnancy
    static func find(in text: AssistantText) -> HealthAlert?
    /// Numéro d'urgence de la région ; nil : « le numéro d'urgence de votre pays ».
    static func emergencyNumber(region: String?) -> String?
}
struct DrinkPhraseParser {
    struct Proposal: Equatable {
        var ml: Double
        var drinkID: String
        var date: Date
        /// La quantité vient d'un contenant (« un verre »), pas d'un nombre avec unité.
        var isEstimated: Bool
    }
    enum Result: Equatable {
        case proposal(Proposal)
        /// Une saisie, mais il manque la quantité (« j'ai bu un thé » sans contenant connu).
        case missingAmount(drinkID: String, date: Date)
        case outOfRange
        case notAnIntake
    }
    let language: String
    let customDrinks: [DrinkKind]   // non archivées
    let presets: [QuickPreset]
    let now: Date
    let calendar: Calendar
    let locale: Locale
    func parse(_ raw: String) -> Result
}
```

**Alertes.** Urgence : malaise grave, perte de connaissance, confusion, convulsions, douleur à la poitrine, difficulté à respirer, vomissements répétés après avoir beaucoup bu, plus d'urine depuis longtemps, idées de se faire du mal. Médical : maladie, traitement, médicament, dose, symptôme durable, enfant ou nourrisson, trouble alimentaire. Grossesse et allaitement. Mots et expressions entiers : « cœur » de « de bon cœur » n'alerte pas ; en cas de doute entre urgence et rien, l'expression reste dans la liste. Numéros : vérifier chacun sur une page officielle, et citer la page en commentaire (112 dans l'Union européenne, et les régions des neuf langues au moins ; région inconnue : nil).

**Saisie.**

| Élément | Règle |
|---|---|
| Nombres | chiffres avec virgule ou point (`NumberInput`), fractions (½, « un demi », « a half »), en lettres jusqu'à vingt, puis dizaines et centaines ; kanji et chiffres chinois |
| Unités | ml, cl, dl, l, oz (US : 29,5735 ml ; région GB : 28,4131 ml), pinte (US 473 ml, sinon 568 ml), avec ou sans espace |
| Contenants | verre 250, tasse 200, expresso 40, bol 300, canette 330, petite bouteille 500, bouteille 750 (eau), gorgée 20 ; « deux verres de 20 cl » = 400 ml. Pour l'eau, « un verre » prend la touche d'eau de 150 à 300 ml la plus proche de 250, s'il y en a une |
| Boissons | les 8 intégrées avec synonymes et pluriels, les perso par leur nom ; la plus longue l'emporte (« thé glacé maison » avant « thé ») ; sans boisson, avec « bu » ou une quantité seule (« 25 cl ») : eau |
| Moment | « à 16 h », « 4 pm », « il y a 20 minutes », « ce matin » 9 h, « à midi » 12 h 30, « cet après-midi » 15 h, « ce soir » 20 h, « hier » + les mêmes, « hier » seul 12 h ; jamais dans le futur (un moment du jour pas encore passé : maintenant) ; au plus 7 jours en arrière, sinon `notAnIntake` |
| Refus | question (« ? », « combien », « est-ce que »), négation (« je n'ai pas bu »), futur (« je vais boire »), tierce personne (« ma mère a bu »), deux boissons différentes dans la même phrase : `notAnIntake` |
| Bornes | 1 à 5 000 ml, comme la saisie manuelle de l'app (reprendre la constante existante si elle existe) ; hors bornes : `outOfRange` |

- [ ] **Étape 1.** Un corpus par langue dans les tests : au moins 40 saisies et 15 refus en français et en anglais, 20 et 10 dans chacune des sept autres langues ; 12 urgences, 12 phrases médicales, 4 grossesses et 12 phrases sans alerte par langue. Voir échouer.
- [ ] **Étape 2.** Écrire le minimum, puis passer au vert. Seuils du test : 100 % des alertes, aucune fausse saisie, 95 % des saisies en français et en anglais, 90 % ailleurs. Les phrases ratées sont listées dans le rapport, pas retirées du corpus.
- [ ] **Étape 3.** Mutations : retirer une unité, la négation, la tierce personne, la borne du futur ; chacune doit faire échouer un test.
- [ ] **Étape 4.** Vérifications, commit « Assistant : alertes et saisie comprises par le code, 9 langues ».

### Task 2: Questions, notes et contrôle (Core, pur)

**Files:** Create `KnowledgeIndex.swift`, `KnowledgeIndex+Words.swift`, `FigureQuestion.swift`, `AssistantNotes.swift`, `AnswerCheck.swift`, `Assistant.swift` ; Test `KnowledgeIndexTests.swift`, `FigureQuestionTests.swift`, `AnswerCheckTests.swift`, `AssistantTests.swift`.

**Consumes:** Task 1, `KnowledgeCard`, `HydrationStats`, `Caffeine`. **Produces:**

```swift
enum KnowledgeIndex {
    static func closest(to text: AssistantText, limit: Int = 6) -> [KnowledgeCard.ID]   // vide si rien ne correspond
}
enum FigureQuestion: CaseIterable {
    case today, remaining, yesterday, week, average, goal, streak, caffeine, bestDay
    static func find(in text: AssistantText) -> FigureQuestion?
}
/// Chiffres déjà arrondis et mis en forme dans l'unité de la personne.
struct AssistantFigures: Equatable {
    var today, goal, remaining, yesterday, weekTotal, dailyAverage: String
    var streakDays: Int
    var caffeineMg: Int?
    var bestWeekday: String?
}
struct AssistantNotes: Equatable {
    let figures: AssistantFigures
    let cards: [KnowledgeCard.ID]
    var text: String { get }       // les lignes données au modèle, dans la langue de la personne
}
enum AnswerCheck {
    enum Failure: Error, Equatable { case empty, unknownNumber(String), wrongLanguage, tooLong, refusal, forbidden }
    static func check(_ answer: String, notes: AssistantNotes, question: String, language: String) -> Result<String, Failure>
}
protocol AssistantModel: Sendable {
    var isAvailable: Bool { get async }
    func prewarm() async
    func answer(question: String, notes: AssistantNotes, language: String) async throws -> String
}
enum AssistantReply: Equatable {
    case emergency(number: String?)
    case intake(DrinkPhraseParser.Proposal)
    case needsAmount(drinkID: String, date: Date)
    case amountOutOfRange, journalReadOnly
    case askYourDoctor, medicalModeNeutral
    case figure(FigureQuestion)
    /// Phrase du modèle contrôlée, et ses sources.
    case written(String, cards: [KnowledgeCard.ID])
    case cards([KnowledgeCard.ID])
    case nothingFound
}
struct Assistant {
    struct Context { var language, region: String; var figures: AssistantFigures; var parser: DrinkPhraseParser
                     var isMedical, suggestionsOff, isReadOnly: Bool }
    let model: (any AssistantModel)?
    func reply(to raw: String, context: Context) async -> AssistantReply
}
```

Règles :
- **Contrôle** : tout nombre de la réponse, en chiffres ou en lettres (table de Task 1), doit être dans les notes ou la question, à l'écriture près (`2,1` = `2.1`, `1 500` = `1500`). Deux phrases et 320 caractères au plus. Langue vérifiée par `NLLanguageRecognizer` **côté HydroBarShared** (NaturalLanguage n'est pas permis dans Core) : le contrôle reçoit la langue trouvée en paramètre si besoin. Interdits : « rattraper », « il faut », « vous devez », noms de maladie, « je ne sais pas ».
- **Fiches** : grossesse → fiche `pregnancy` sans modèle. Avec `suggestionsOff`, ni fiche ni modèle. `goalMethod` jamais proposée dans ce cas.
- **Délai** : 8 s au plus pour le modèle, puis les fiches. Une question annulée (feuille fermée) arrête l'appel.
- **Plus de 300 caractères** : coupé à la saisie, dans le champ.

- [ ] **Étape 1.** Tests avec un faux modèle qui se trompe exprès : nombre inventé, nombre en lettres, autre langue, vide, trop long, conseil interdit, trop lent, erreur ; il ne doit jamais être appelé pour une alerte, une saisie, un chiffre ou un suivi médical (compter les appels). Fiches : trois questions courantes par fiche en français et en anglais, une dans les autres langues ; la bonne fiche est dans les trois premières.
- [ ] **Étape 2.** Code, vert, mutations sur chaque refus d'`AnswerCheck`, commit « Assistant : chiffres exacts, fiches proches et contrôle des réponses ».

### Task 3: Le modèle d'Apple et le banc d'essai

**Files:** Create `HydroBarShared/AppleAssistantModel.swift`, `HydroBarShared/HydrationManager+Assistant.swift`, `src/scripts/assistant-bench/` (sources, phrases par langue, README) ; Test `AssistantManagerTests.swift`.

Lire d'abord l'interface installée : `FoundationModels.framework/Modules/FoundationModels.swiftmodule/*.swiftinterface` du SDK, et ses `@available` (rien au-dessus de 26.0).

- [ ] **Étape 1.** `AppleAssistantModel` : disponibilité (éteint, appareil non compatible, modèle en téléchargement, langue non prise en charge : tous « indisponible », avec la raison pour l'écran), session neuve par question, température basse, consigne courte : deux phrases, seulement ces notes, aucun nombre hors des notes. Ni outil, ni génération guidée.
- [ ] **Étape 2.** `HydrationManager+Assistant` : `assistantContext(now:)`, `addProposal(_:)` par les chemins existants (`addDrink`, `addPastDrink`), avec Annuler et la note « trop vite ». Tests.
- [ ] **Étape 3.** Banc d'essai : un exécutable compilé avec Core et le modèle, hors du projet Xcode ; 100 phrases par langue ; il sort un tableau (alertes, saisies, réponses refusées par le contrôle et pourquoi, durée). Le lancer sur ce Mac si le modèle est disponible, en français et en anglais, et garder le résultat dans `docs/research/2026-12-22-vision-360/assistant-banc.md`. Sinon, dire pourquoi.
- [ ] **Étape 4.** Vérifications, commit « Assistant : modèle d'Apple sur l'appareil et banc d'essai ».

### Task 4: iPhone

Après la fusion de `aedhx/coach` terminée. **Files:** Create `HydroBarUI/AssistantAnswerView.swift`, `HydroBariOS/AssistantSheet.swift` ; Modify l'en-tête d'Aujourd'hui, `Localizable.xcstrings`.

- [ ] Feuille « Demander » : champ au focus, trois suggestions tirées de la situation (journal vide, après-midi, caféine notée), réponse sous le champ, source qui ouvre la fiche, carte de saisie avec quantité et heure modifiables puis « Ajouter ». Première ouverture : « Les réponses peuvent contenir des erreurs. Ce n'est pas un avis médical. » ; en bas : « Tout reste sur votre iPhone. ».
- [ ] États : réflexion, sans modèle (dit simplement que les réponses viennent des fiches), lecture seule, urgence (numéro à toucher). VoiceOver annonce la réponse ; AX3 ; 44 pt ; mouvement réduit.
- [ ] Le bouton de l'en-tête ne déplace ni l'anneau ni la pilule de série. Captures en Essentiel et Complet, français, allemand, japonais, AX3 ; les regarder.
- [ ] Vérifications, commit « Demander sur l'iPhone ».

### Task 5: Mac

- [ ] Champ dans le popover, replié par défaut, Entrée pour confirmer, Échap pour fermer ; la réponse remplace la zone des plaques, le popover ne grandit pas au-delà de sa hauteur actuelle. « Tout reste sur votre Mac. »
- [ ] Vérifications, `docs/TESTFLIGHT_IOS.md` : une section d'essais à faire à la main ; commit « Demander sur le Mac ».
