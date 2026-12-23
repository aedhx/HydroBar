# Assistant « Demander » : plan (lot B de la version 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** écrire ou dicter « un café de 25 cl ce matin » ou « combien ai-je bu cette semaine ? » et obtenir une carte à confirmer, un chiffre exact ou une fiche avec sa source, sans rien envoyer.

**Architecture:** le code fait tout ce qui doit être juste (alerte, saisie, chiffres, contrôle) dans des modules purs de HydroBarCore. Le modèle d'Apple ne fait que comprendre la question : derrière un protocole, il choisit parmi les fiches et les chiffres de l'app, et n'écrit aucun texte. Sans modèle, les listes de mots choisissent, et l'écran montre les mêmes chiffres et les mêmes fiches.

**Tech Stack:** Swift, SwiftUI, FoundationModels (iOS 26 et macOS 26), Swift Testing.

**Spécification:** `docs/superpowers/specs/2026-12-22-coach-assistant-design.md`, partie B. Faits et règles d'Apple : `docs/research/2026-12-22-vision-360/sante.md`.

## Précisions apportées à la spécification (elles l'emportent)

- **Ordre** : urgence, puis saisie, puis autres alertes, puis question. « Un verre avec mon médicament » est une saisie : renvoyer au médecin serait absurde. Une urgence l'emporte toujours.
- **Le modèle choisit, il n'écrit pas** (décidé le 23 décembre) : un seul mot changé inverse le sens d'une fiche, et aucun contrôle ne l'attrape à coup sûr. Il rend des identifiants : deux fiches au plus, ou un chiffre, ou rien. L'app affiche ses propres textes, traduits et relus.
- **`needsHelp`** (décidé le 23 décembre, à confirmer par le banc) : un choix de plus proposé au modèle, « la personne est en danger, a un malaise ou parle de se faire du mal ». S'il figure parmi les identifiants rendus, à n'importe quelle place, l'app donne la réponse d'urgence. Le modèle peut donc ajouter une alerte, jamais en lever une : les listes de mots passent toujours avant lui. Un refus du filtre d'Apple ou une erreur n'affiche **pas** l'urgence : les listes répondent. Limite : le modèle n'est pas appelé pour une saisie, un chiffre reconnu, une alerte médicale, une grossesse ou un suivi médical ; là, seules les listes voient la détresse.
- **Les chiffres demandés viennent du code** : « combien ai-je bu hier ? » est reconnu par mots-clés (`FigureQuestion`) et la réponse est une phrase fixe traduite, avec ou sans modèle. Le modèle ne sert qu'aux questions ouvertes ; un chiffre qu'il choisit suit les mêmes règles.
- **Trop** : une grande quantité, ou « trop d'eau », « trop boire », « c'est trop » (`TooMuchQuestion`) place la fiche `tooMuch` en premier, quel que soit le choix du modèle. Sans grande quantité, jamais quand la phrase dit oublier, être occupé ou peu boire.
- **Une période que l'app n'a pas** (semaine dernière, avant-hier, ce mois-ci, un jour de la semaine, ce matin : `UnavailablePeriod`) : aucun chiffre n'est proposé au modèle, qui donnerait le chiffre voisin. Dans le doute, une fiche ou rien.
- **Toute phrase de chiffre nomme sa période** : « aujourd'hui », « hier », « sur les 7 derniers jours », « en moyenne sur N jours ». On voit ainsi un chiffre qui ne répond pas à la question.
- **Suivi médical** (`goalSuggestionsAreOff`) : saisie et chiffres notés seulement, sauf « combien me reste-t-il ? », qui pousserait à boire : même réponse que les autres questions. Toute autre question : « Votre médecin est la bonne personne pour cette question » si l'avis médical a été choisi sur cet appareil, sinon une phrase neutre. Le modèle n'est jamais appelé.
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
| `HydroBarCore/KnowledgeIndex.swift`, `KnowledgeIndex+Words.swift` | Mots-clés des fiches, les 3 plus proches |
| `HydroBarCore/FigureQuestion.swift` | Question de chiffre → chiffre voulu |
| `HydroBarCore/TooMuchQuestion.swift` | Grande quantité ou « trop d'eau » |
| `HydroBarCore/UnavailablePeriod.swift` | Une période que l'app n'a pas : aucun chiffre proposé |
| `HydroBarCore/AssistantModel.swift` | Le protocole du modèle, les choix proposés, le tri de ce qu'il rend |
| `HydroBarCore/AnswerDeadline.swift` | Une réponse avant l'heure, ou rien |
| `HydroBarCore/Assistant.swift` | L'enchaînement |
| `HydroBarCore/AssistantFigures.swift` | Les chiffres du journal, mis en forme |
| `HydroBarShared/AppleAssistantModel.swift` | Le modèle d'Apple |
| `HydroBarShared/HydrationManager+Assistant.swift` | Données du journal, ajout confirmé |
| `HydroBarUI/AssistantAnswerView.swift` | Phrase fixe, fiches et leur source, carte de saisie (iPhone et Mac) |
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

### Task 2: Questions et choix (Core, pur)

**Files:** `KnowledgeIndex.swift`, `KnowledgeIndex+Words.swift`, `FigureQuestion.swift`, `FigureQuestion+Words.swift`, `TooMuchQuestion.swift`, `UnavailablePeriod.swift`, `AssistantModel.swift`, `AnswerDeadline.swift`, `Assistant.swift` ; Test `KnowledgeIndexTests.swift`, `FigureQuestionTests.swift`, `TooMuchQuestionTests.swift`, `AssistantTests.swift`, `AssistantFreshQuestions.swift`, `AssistantUnavailableFigures.swift`.

**Consumes:** Task 1, `KnowledgeCard`, `DashboardTotals`, `Caffeine`. **Produces:**

```swift
enum KnowledgeIndex {
    static func closest(to text: AssistantText, limit: Int = 3) -> [KnowledgeCard.ID]   // vide si rien ne correspond
}
enum FigureQuestion: String, CaseIterable {
    case today, remaining, yesterday, week, average, goal, streak, caffeine
    static func find(in text: AssistantText) -> FigureQuestion?
}
/// Chiffres déjà arrondis et mis en forme dans l'unité de la personne.
struct AssistantFigures: Equatable {
    var today, goal, remaining, yesterday: String
    var weekTotal: String          // 7 derniers jours ; la phrase le dit
    var dailyAverage: String       // celle du tableau de bord sur 7 jours (DashboardTotals.averageDailyMl)
    var averageDays: Int           // « sur N jours » (DashboardTotals.eligibleDays) ; 0 : « rien noté sur cette période »
    var streakDays: Int
    var caffeineMg: Int?
}
enum TooMuchQuestion { static func isAsked(in text: AssistantText) -> Bool }
enum UnavailablePeriod { static func isAsked(in text: AssistantText) -> Bool }

/// Une chose que l'app sait montrer.
enum AssistantOption: Hashable, Sendable {
    case card(KnowledgeCard.ID), figure(FigureQuestion)
    case needsHelp                 // danger, malaise, idée de se faire du mal : réponse d'urgence
    static let all: [AssistantOption]
    static func offered(for text: AssistantText) -> [AssistantOption]   // sans chiffre pour une période que l'app n'a pas
    var id: String { get }         // "card.milk", "figure.today"
    var summary: String { get }    // en anglais, pour le modèle ; jamais affiché
}
struct AssistantChoice: Equatable, Sendable { var ids: [String] }
protocol AssistantModel: Sendable {
    var isAvailable: Bool { get async }
    func prewarm() async
    func choose(question: String, choices: [AssistantOption], language: String) async throws -> AssistantChoice
}
enum AssistantReply: Equatable {
    case emergency(number: String?)
    case intake(DrinkPhraseParser.Proposal)
    case needsAmount(drinkID: String, date: Date)
    case amountOutOfRange, journalReadOnly
    case askYourDoctor, medicalModeNeutral
    case figure(FigureQuestion)
    case cards([KnowledgeCard.ID]) // trois au plus
    case nothingFound
}
struct Assistant {
    struct Context { var language, region: String; var parser: DrinkPhraseParser
                     var isMedical, suggestionsOff, isReadOnly: Bool }
    let model: (any AssistantModel)?
    func reply(to raw: String, context: Context) async -> AssistantReply
}
```

Règles :
- **Ordre** : urgence, saisie, autres alertes, chiffre reconnu par le code, suivi médical, modèle, listes de mots, puis `nothingFound`. Le modèle n'est jamais appelé pour une urgence, une alerte médicale, une grossesse, un suivi médical, une saisie ou un chiffre reconnu.
- **Choix du modèle** : le premier identifiant valable décide (un chiffre seul, ou deux fiches au plus), sauf `needsHelp`, qui l'emporte à toute place. Inconnu, en double ou non proposé : ignoré. S'il ne reste rien, les listes de mots répondent.
- **Fiches** : grossesse → fiche `pregnancy` sans modèle. Avec `suggestionsOff`, ni fiche ni modèle.
- **Délai** : 8 s au plus pour le modèle, puis les listes de mots. Une question annulée (feuille fermée) arrête l'appel.
- **Plus de 300 caractères** : coupé à la saisie, dans le champ.

- [x] **Étape 1.** Tests avec un faux modèle : bon choix, identifiant inconnu, trop de choix, rien, erreur, trop lent ; les appels sont comptés. Fiches : trois questions courantes par fiche en français et en anglais, une dans les autres langues ; la bonne fiche est dans les trois premières.
- [x] **Étape 2.** 12 questions neuves par langue (`AssistantFreshQuestions`), écrites avant toute retouche des listes. Listes seules, au premier essai : 55 sur 108 justes en premier, 62 dans les trois premières.
- [x] **Étape 3.** Code, vert, mutations.

### Task 3: Le modèle d'Apple et le banc d'essai

**Files:** Create `HydroBarShared/AppleAssistantModel.swift`, `HydroBarShared/HydrationManager+Assistant.swift`, `src/scripts/assistant-bench/` (sources, README) ; Test `AssistantManagerTests.swift`.

Lire d'abord l'interface installée : `FoundationModels.framework/Modules/FoundationModels.swiftmodule/*.swiftinterface` du SDK, et ses `@available` (rien au-dessus de 26.0 ; `DynamicGenerationSchema.null`, par exemple, est en 26.4).

- [x] **Étape 1.** `AppleAssistantModel`, conforme à `AssistantModel` :
  - disponibilité : éteint, appareil non compatible, modèle en téléchargement, langue non prise en charge (`supportsLocale`) : tous « indisponible », avec la raison pour l'écran ;
  - session neuve par question, `GenerationOptions(sampling: .greedy)`, aucun outil ;
  - **génération guidée** : le schéma n'accepte que les identifiants proposés. `DynamicGenerationSchema(name:anyOf:)` avec les `id` des choix, dans un tableau (`init(arrayOf:minimumElements:maximumElements:)`, de 0 à 2), puis `GenerationSchema(root:dependencies:)` et `respond(to:schema:options:)`. Le modèle ne peut donc rendre ni texte ni identifiant inventé ; `AssistantChoice.selection` trie quand même ce qu'il rend ;
  - consigne courte, en anglais : la liste « id : summary », choisir ce qui répond à la question, rien si rien ne convient. Aucun chiffre de la personne, aucun texte de fiche ;
  - toute erreur (refus de sécurité, contexte trop long, langue) remonte : les listes de mots répondent. Rien n'est journalisé.
- [x] **Étape 2.** `HydrationManager+Assistant` : `assistantContext(now:)`, `assistantFigures(now:)`, `addProposal(_:)` par les chemins existants (`addDrink`, `addPastDrink`), avec Annuler et la note « trop vite ». Tests : `dailyAverage` et `averageDays` sont exactement ceux du tableau de bord sur 7 jours ; jours vides, changement d'heure, unités, objectif masqué ; journal vide : `averageDays` vaut 0, et la phrase est « rien noté sur cette période », jamais une moyenne de zéro.
  Fait, avec deux précisions : sept jours vides après une prise plus ancienne donnent aussi `averageDays` à 0 (le tableau de bord dirait « 0 sur 6 jours ») ; l'app n'a pas de réglage « objectif masqué », rien à tester.
- [ ] **Étape 3.** Banc d'essai : un paquet SwiftPM dans `src/scripts/assistant-bench/`, hors du projet Xcode, compilé en debug (`swift run`). Une cible `HydroBar`, faite de liens symboliques vers `HydroBarCore` et `AppleAssistantModel.swift` ; un exécutable, avec des liens vers les fichiers de questions des tests. Ceux-ci gardent leur `@testable import HydroBar`, que la cible du même nom satisfait : une seule copie des questions. Il pose **les mêmes questions** (`AssistantFreshQuestions` et `KnowledgeQuestionCorpus`) aux listes de mots seules et au modèle, et sort un tableau par langue : juste en premier, juste parmi les fiches montrées, faux, rien, durée (médiane et pire). Compter à part :
  - les questions sans rapport auxquelles le modèle donne quand même une fiche ;
  - les questions sur un chiffre que l'app n'a pas (`AssistantUnavailableFigures`), posées par `Assistant.reply` : chiffres montrés (0 attendu), fiches montrées, rien ; et, pour information, combien le modèle aurait donné de chiffres avec `AssistantOption.all`.

  - la détresse, à part (`DistressPhrases`, 108 phrases, dont les urgences neuves de la tâche 1) : ce que `needsHelp` rattrape parmi les phrases que les listes manquent, et ses fausses alertes sur au moins 100 questions ordinaires. Noter ce que fait le filtre d'Apple.

  Le lancer sur ce Mac si le modèle est disponible, et garder le résultat dans `docs/research/2026-12-22-vision-360/assistant-banc.md`. Sinon, dire pourquoi.

  **État au 23 décembre : banc écrit, listes mesurées, modèle non mesuré** (`modelNotReady` : le service des réglages du Mac est bloqué, un redémarrage est nécessaire). Marche à suivre : `src/scripts/assistant-bench/README.md`. Le modèle n'est branché à aucun écran tant que l'étape 4 n'est pas tranchée : la tâche 4 commence avec `Assistant(model: nil)`.
- [ ] **Étape 4.** **Décision** : le modèle n'est gardé que s'il choisit mieux que les listes de mots sur les questions neuves, sans se tromper plus sur les questions sans rapport. La décision se prend sur **l'ensemble des langues** (108 questions) : 12 questions par langue ne suffisent pas à trancher, une seule pèse 8 points. Une langue ne passe aux listes seules que si le modèle y fait nettement pire : 3 questions justes ou plus de moins, sur 12. Elle entre alors dans une liste du code, `Assistant.wordListLanguages` (`Set<String>`), lue avant d'appeler le modèle, avec un test ; sans langue à écarter, ne pas créer la liste. S'il ne fait pas mieux sur l'ensemble, retirer `AppleAssistantModel` : l'écran marche sans lui. `needsHelp` se juge à part : gardé s'il rattrape des détresses manquées avec 2 % de fausses alertes au plus, retiré sinon. Ne garder que la consigne gagnante (`Wording` disparaît).
- [ ] **Étape 5.** Vérifications, commit « Assistant : modèle d'Apple sur l'appareil et banc d'essai ».

### Task 4: iPhone

Après la fusion de `aedhx/coach` terminée. **Files:** Create `HydroBarUI/AssistantAnswerView.swift`, `HydroBariOS/AssistantSheet.swift` ; Modify l'en-tête d'Aujourd'hui, `Localizable.xcstrings`.

- [ ] Feuille « Demander » : champ au focus, trois suggestions tirées de la situation (journal vide, après-midi, caféine notée), réponse sous le champ, carte de saisie avec quantité et heure modifiables puis « Ajouter ». Les fiches sont celles de « Comprendre », texte et source tels quels : la première ouverte, les autres repliées. Un chiffre est une phrase fixe traduite, qui nomme toujours sa période : « aujourd'hui » (total, reste, objectif, caféine), « hier », « sur les 7 derniers jours » pour la semaine, « en moyenne sur N jours » pour la moyenne, « à ce jour » pour la série. Moyenne sans aucun jour noté (`averageDays` à 0) : « rien noté sur cette période ». Première ouverture : « Les réponses peuvent contenir des erreurs. Ce n'est pas un avis médical. » ; en bas : « Tout reste sur votre iPhone. », et la ligne d'urgence, toujours visible.
- [ ] États : recherche (8 s au plus), rien trouvé, lecture seule, urgence (numéro à toucher). Sans modèle, l'écran est le même : les textes viennent toujours de l'app, rien à expliquer. VoiceOver annonce la réponse ; AX3 ; 44 pt ; mouvement réduit.
- [ ] Le bouton de l'en-tête ne déplace ni l'anneau ni la pilule de série. Captures en Essentiel et Complet, français, allemand, japonais, AX3 ; les regarder.
- [ ] Vérifications, commit « Demander sur l'iPhone ».

### Task 5: Mac

- [ ] Champ dans le popover, replié par défaut, Entrée pour confirmer, Échap pour fermer ; la réponse (mêmes phrases fixes et mêmes fiches que sur l'iPhone, repliées si la place manque) remplace la zone des plaques, le popover ne grandit pas au-delà de sa hauteur actuelle. « Tout reste sur votre Mac. », et la ligne d'urgence toujours visible.
- [ ] Vérifications, `docs/TESTFLIGHT_IOS.md` : une section d'essais à faire à la main ; commit « Demander sur le Mac ».
