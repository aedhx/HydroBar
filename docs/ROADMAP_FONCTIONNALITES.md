# Roadmap fonctionnelle — HydroBar

> Propositions de fonctionnalités, classées par rapport valeur / effort.
> Complète l'[audit technique](AUDIT_TECHNIQUE.md), qui traite lui de la dette
> existante. Les deux se croisent : plusieurs fonctionnalités ci-dessous **exigent**
> qu'un point d'audit soit traité d'abord — c'est indiqué à chaque fois.
>
> Le document et le tableau suivent l'ordre de **priorité**, pas celui des
> identifiants : `F1`…`F21` sont des étiquettes stables, référencées depuis l'audit
> et la spec, donc jamais renumérotées. F17 à F21 ont été ajoutées après
> l'implémentation des deep links, en relisant le code.

## Vue d'ensemble

| # | Fonctionnalité | Valeur | Effort | Prérequis |
|---|---|---|---|---|
| **F1** | **Deep links `hydrobar://`** ✅ livré | ⭐⭐⭐⭐⭐ | — | — |
| **F2** | **App Intents / Shortcuts** ✅ v2.0 | ⭐⭐⭐⭐⭐ | — | F1 (validation partagée) |
| **F3** | **Lancement au démarrage** ✅ livré | ⭐⭐⭐⭐⭐ | — | — |
| **F18** | **Repère d'allure sur l'anneau** ✅ livré | ⭐⭐⭐⭐ | — | — |
| **F4** | **Export des données (CSV / JSON)** ✅ v2.0 | ⭐⭐⭐⭐ | — | F5 |
| **F5** | **Journal d'événements + historique illimité** ✅ v2.0 | ⭐⭐⭐⭐ | — | P1-2 |
| **F17** | **Journal du jour + suppression à l'unité** ✅ v2.0 | ⭐⭐⭐⭐ | — | F5 |
| **F6** | **Rappels intelligents** ✅ v2.0 | ⭐⭐⭐⭐ | — | P0-3, F5 |
| **F7** | Accessibilité (VoiceOver, contrastes) | ⭐⭐⭐⭐ | 1,5 j | — |
| **F8** | **Onboarding au premier lancement** ✅ v2.0 | ⭐⭐⭐ | — | — |
| **F19** | **Snooze des rappels** ✅ v2.0 | ⭐⭐⭐ | — | — (plage horaire déjà faite) |
| **F20** | **Raccourcis globaux au-delà des presets** ✅ v2.0 | ⭐⭐⭐ | — | — |
| **F9** | Types de boissons | ⭐⭐⭐ | 2 j | F5 |
| **F10** | Widget + contrôles Control Center | ⭐⭐⭐ | 1 j | P0-6 |
| **F11** | Synchronisation iCloud | ⭐⭐⭐ | 3 j | F5 |
| **F12** | Mises à jour automatiques (Sparkle) | ⭐⭐⭐ | 1,5 j | P3-6 |
| **F13** | Distribution Homebrew | ⭐⭐ | 3 h | P3-6 |
| **F21** | **Suggestion d'objectif** ✅ v2.0 | ⭐⭐ | — | F8 (idéalement) |
| **F14** | Interactions barre de menu (molette, alt-clic) | ⭐⭐ | 1 j | P2-1 |
| **F15** | Plugin Stream Deck | ⭐⭐ | 1 j | F1 |
| **F16** | **Tableau de bord** ✅ livré en local, dans le popover (sans fenêtre) | ⭐⭐ | — | — |

---

## Ce qui est intégrable aujourd'hui

> Établi lors de la revue n°2 (octobre 2026), contre le code réel.
> Voir [AUDIT_TECHNIQUE.md § Revue n°2](AUDIT_TECHNIQUE.md#revue-n2--octobre-2026).

**La réponse courte : oui pour la périphérie, non pour le cœur.** Tout ce qui
touche à la donnée bute sur le même prérequis — et ce constat est partagé,
indépendamment, par le backlog produit de la branche
`docs/product-backlog`.

> **Mise à jour (revue n°3).** La passe de corrections a soldé l'audit : l'unité
> ml, R2-7, R2-8 et la dette du widget sont livrés, et le widget fonctionne enfin
> (son App Group était vide, voir audit R3-3). Le prérequis de F5 se réduit à
> l'injection de dépendances de `HydrationManager`. **iOS est hors périmètre
> pour l'instant** : les pistes qui passaient par un iPhone (Santé via
> Raccourcis, app compagnon) sont mises de côté.
>
> *Révisé le 13 décembre 2026 : l'app iPhone est lancée, Apple Santé inclus — voir `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md`.*

### Intégrable maintenant, sans prérequis

| Feature | Effort | Pourquoi c'est prêt |
|---|---|---|
| ~~**Unité ml** (R2-6)~~ | ✅ | Livrée, avec l'once britannique. |
| **F19** — Snooze | ~3 h | La plage horaire de F18 existe ; les catégories de notification aussi (`setupNotificationCategories`). |
| **F20** — Raccourcis globaux étendus | ~4 h | `DeepLinkAction` définit déjà le vocabulaire (`undo`, `open`). **À faire avec R2-9** : ajouter des raccourcis multiplie les collisions, et elles échouent aujourd'hui en silence. |
| **F8 + F21** — Onboarding et suggestion d'objectif | ~1,5 j | Aucune dépendance. F3 (lancement au démarrage) est déjà là pour y être proposé. |
| **F7** — Accessibilité (suite) | ~1 j | Amorcée avec l'anneau dans F18 ; restent les stats et la barre de menu. |
| **Publication Raycast Store** | ~0,5 j | Le `LICENSE` qui la bloquait est en place. Restent métadonnées et captures. |
| **CLI** `hydrobar add 250` | ~2 h | Une simple enveloppe autour de `open hydrobar://…` — le schéma fait tout le travail. |

### Débloqué par le compte Apple — en attente d'une action de ta part

| Feature | Ce qui manque |
|---|---|
| Notarisation (P3-6) | Le certificat Developer ID. Le script est prêt. |
| **F12** — Sparkle | La notarisation. |
| **F13** — Homebrew | La notarisation. |
| **F10** — Widget | Le Team ID à vérifier (les App Groups en dépendent), puis un test sur un Mac. Le code est prêt : App Group de l'extension, presets réels, timeline jusqu'à minuit, synchro par notification Darwin. Reste le `ControlWidget`. |

### Bloqué par la dette structurelle — c'est là que se joue la suite

**F5 (journal d'événements) est la clé de voûte.** Il conditionne F4 (export),
F6 (rappels adaptatifs), F9 (types de boissons), F11 (iCloud), F17 (journal du
jour) et les statistiques par heure. Six features sur un seul prérequis.

**F2 (App Intents) est faisable techniquement, mais je déconseille de le faire
avant F5.** Les intents s'exécutent dans un processus séparé quand l'app est
fermée. Bâtis sur le `HydrationManager` actuel — un singleton dont l'état vit dans
`@AppStorage` —, ils créeraient un **troisième chemin d'écriture** à côté de l'UI et
des deep links. C'est exactement le motif qui a déjà produit le risque de double
comptage d'`AddWaterIntent` (audit, P4).

### L'ordre que je recommande

1. ~~**Les rapides** : unité ml, R2-7, R2-8~~ — ✅ livrés.
2. **F5** — journal d'événements, avec une migration non destructive et testée,
   en commençant par injecter les dépendances de `HydrationManager` (audit P3-1).
3. **F2** sur cette fondation, puis tout ce que F5 débloque.

En parallèle, dès que le certificat est là : notarisation → Sparkle → Homebrew.

---

## F1 — Deep links `hydrobar://` ⭐⭐⭐⭐⭐ — ✅ livré

**C'était la priorité absolue**, pour une raison simple : ce n'est pas une nouvelle
fonctionnalité, c'est une fonctionnalité **déjà documentée, déjà codée côté client,
et déjà mise en avant dans les réglages de l'app** — qui n'a jamais fonctionné faute
de handler côté app (voir [P0-1](AUDIT_TECHNIQUE.md#p0-1--le-schéma-durl-hydrobar-nexiste-pas--lextension-raycast-ne-peut-pas-fonctionner)).

Une journée de travail rend fonctionnel : l'extension Raycast existante, et une
intégration immédiate avec Alfred, BetterTouchTool, Keyboard Maestro, Stream Deck,
Automator et n'importe quel script shell.

Implémenté : `HydroBar/DeepLink.swift`, `HydroBar/DeepLinkRouter.swift`,
`HydroBar/Info.plist`, `HydroBarTests/DeepLinkParserTests.swift`, et l'extension
Raycast bascule sur `?preset=N` pour suivre les presets réels de l'utilisateur.

📄 **Spécification complète : [`specs/DEEP_LINKS.md`](specs/DEEP_LINKS.md)**

---

## F2 — App Intents / Shortcuts ⭐⭐⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Cinq intents (Log Water, Log a Preset, Get Hydration Status, Undo Last Drink, Set Daily Goal) et trois raccourcis proposés d'office, dans le processus de l'app et validés par `HydrationLimits`. Reste : les Focus Filters, et la traduction des phrases Siri (`AppShortcuts.xcstrings`).

**Le complément indispensable de F1.** Un schéma d'URL est unidirectionnel : il ne
peut rien **renvoyer** (c'est volontaire — voir
[DEEP_LINKS § 4.5](specs/DEEP_LINKS.md#45-ce-que-le-schéma-ne-fera-jamais)). Les App
Intents, eux, retournent des valeurs, sont typés, traduits, et exposés
automatiquement dans Raccourcis, Spotlight et Siri.

La brique existe déjà : `HydroBarWidget/AddWaterIntent.swift`. Elle est simplement
cantonnée au target widget et écrit dans l'App Group au lieu de parler à l'app.

**Intents à exposer :**

| Intent | Entrée | Sortie | Usage typique |
|---|---|---|---|
| `AddWaterIntent` | quantité + unité | nouveau total | Raccourci clavier, automatisation |
| `AddPresetIntent` | preset (énumération dynamique) | nouveau total | Menu Raccourcis |
| `GetHydrationStatusIntent` | — | total, objectif, %, série | Affichage, Raycast « Status » |
| `SetGoalIntent` | quantité | confirmation | Ajustement selon l'activité |
| `UndoLastIntent` | — | quantité annulée | Correction |

**Ce que ça débloque concrètement :**

- **Automatisations Raccourcis** : « à 9 h, si mon Mac est déverrouillé, ajouter un
  verre », « quand je lance Zoom, rappeler de boire ».
- ~~**Health sur iOS**~~ — *hors périmètre (décision d'octobre 2026 : pas d'iOS
  pour l'instant).* macOS n'a pas HealthKit ; le seul chemin passait par un
  raccourci qui enregistre un échantillon de santé sur un iPhone synchronisé.
  L'item a été retiré de la roadmap du README. *Révisé le 13 décembre 2026 : l'app iPhone est lancée, Apple Santé inclus — voir `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md`.*
- **Focus Filters** (`SetFocusFilterIntent`) : suspendre automatiquement les rappels
  pendant un mode de concentration — une alternative **fiable** à
  `INFocusStatusCenter`, qui demande une autorisation dédiée et échoue aujourd'hui en
  silence (voir [P0-3](AUDIT_TECHNIQUE.md#p0-3--la-synchronisation-focus-mode-ne-peut-jamais-sactiver)).

**Point d'attention.** Les intents s'exécutent dans un processus distinct quand l'app
est fermée. Ils doivent passer par la même couche de validation et de persistance que
les deep links et l'UI — sinon trois chemins d'écriture divergents, et des bugs de
double comptage comme celui déjà latent dans
[`AddWaterIntent.swift`](AUDIT_TECHNIQUE.md#p4--cosmétique-et-code-mort).

---

## F3 — Lancement au démarrage ⭐⭐⭐⭐⭐ — ✅ livré

**Fonctionnalité de base manquante.** Aucune trace de `ServiceManagement` ou de
`SMAppService` dans le code. Une app de barre de menu qu'il faut relancer à la main
après chaque redémarrage ne remplit pas son rôle : elle est censée être là, discrète,
en permanence. Et un traqueur d'hydratation qui ne tourne pas ne rappelle rien.

```swift
import ServiceManagement

var launchAtLogin: Bool {
    get { SMAppService.mainApp.status == .enabled }
    set {
        do {
            newValue ? try SMAppService.mainApp.register()
                     : try SMAppService.mainApp.unregister()
        } catch {
            Logger.app.error("Launch at login: \(error)")
        }
    }
}
```

À proposer dans l'onboarding (F8) et dans les réglages. Gérer le cas
`.requiresApproval` (macOS 13+ : l'utilisateur doit valider dans Réglages Système →
Ouverture) en affichant un lien vers le bon panneau.

Implémenté dans `HydroBar/LaunchAtLogin.swift`, avec un interrupteur dans une
nouvelle section « General » des réglages.

Deux choix qui méritent d'être notés :

- **Aucune préférence n'est stockée.** La source de vérité est le système : on relit
  `SMAppService.mainApp.status` à l'ouverture des réglages, parce que l'utilisateur
  peut désactiver l'élément d'ouverture dans Réglages Système sans passer par l'app.
  Mémoriser un booléen de notre côté garantirait de mentir tôt ou tard.
- **Les échecs sont visibles.** `register()` échoue régulièrement en développement
  (app lancée depuis DerivedData, signature absente) ; le message système est affiché
  sous l'interrupteur. Le statut `.requiresApproval` de macOS 13+ a son propre message
  et un lien vers le bon panneau des Réglages Système — sans ça, l'app est enregistrée,
  ne démarre pas, et rien ne l'explique.

---

## F18 — Repère d'allure sur l'anneau ⭐⭐⭐⭐ — ✅ livré

**Le meilleur rapport valeur / effort de cette liste après F3.**

À 9 h du matin, l'anneau affiche 15 % et se lit comme un échec — alors que tout va
bien. Le problème n'est pas la donnée, c'est la référence : `ProgressRingView` compare
la consommation à l'objectif **de la journée entière**, jamais à l'objectif
*intermédiaire* de l'heure qu'il est.

Un repère sur l'anneau (une graduation à la position « où vous devriez en être »)
change la lecture du seul écran que l'utilisateur regarde vraiment :

- en retard → le remplissage s'arrête avant le repère, et c'est actionnable ;
- dans les temps → le remplissage dépasse le repère, même à 15 %.

L'allure attendue se calcule à partir d'une plage horaire active (8 h → 22 h par
défaut, réglable) : `attendu = objectif × (temps écoulé dans la plage / durée de la
plage)`. Aucune nouvelle donnée n'est stockée.

Implémenté dans `HydroBar/HydrationPace.swift` (calcul pur, 14 tests) et
`HydroBar/ProgressRingView.swift` (repère + légende). Ce qui a été décidé en chemin :

- **Avant l'ouverture de la plage, pas de repère du tout** — pas un repère à 0 %.
  À 6 h du matin, rien n'est encore attendu ; afficher une graduation serait du bruit.
  Après la fermeture, le repère est à 100 %.
- **Le repère est une forme, pas une couleur** : une graduation qui traverse la bande
  de l'anneau. Il reste lisible en cas de daltonisme comme en niveaux de gris — le
  reproche exact que F7 adresse à l'anneau actuel, bleu → vert.
- **VoiceOver annonce l'ensemble d'un bloc** (`accessibilityElement(children: .ignore)`) :
  pourcentage, quantités et allure en une phrase, au lieu de quatre fragments
  décousus. C'est une partie de F7 prise au passage.
- **Les plages qui passent minuit sont refusées**, dans l'UI comme dans le calcul :
  la journée d'hydratation est remise à zéro à 0 h, une plage 22 h → 6 h porterait
  donc sur deux journées de données différentes.

La plage horaire ainsi introduite est la moitié du travail de F19 (silence hors
heures actives), qui passe de 4 h à ~3 h.

---

## F4 — Export des données ⭐⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Export CSV quotidien, sauvegarde JSON du journal, restauration par fusion idempotente (identifiants). Un historique de la v1 se restaure aussi.

Présent dans la roadmap du README, et c'est aussi une question de confiance : des
données qu'on ne peut pas sortir sont des données prises en otage.

- **CSV** (`date,amount_ml,target_ml,goal_reached`) pour Excel / Numbers.
- **JSON** pour les scripts et la ré-importation.
- **Import** avec fusion (choix à la collision : garder / remplacer / additionner) —
  c'est ce qui permet de migrer depuis une autre app et de restaurer une sauvegarde.

**Prérequis.** L'historique est aujourd'hui plafonné à 30 jours et *détruit* au-delà
(voir [P1-2](AUDIT_TECHNIQUE.md#p1-2--trois-sources-de-vérité-pour-les-mêmes-données)).
Exporter avant d'avoir corrigé ça, c'est exporter un mois maximum, à vie.

---

## F5 — Journal d'événements + historique illimité ⭐⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Journal `IntakeLog` (pur) + `IntakeLogStore` (dossier injecté), migration depuis historyEntries.json en événements agrégés datés à midi. Format JSON plutôt que SwiftData : quelques centaines de Ko par an, testable sans framework, et réversible si F11 (iCloud) impose SwiftData plus tard.

**C'est le prérequis que je sous-estimais en écrivant cette roadmap.** Un seul
changement de modèle débloque quatre fonctionnalités d'un coup.

> **Avancement (revue n°3).** La moitié « historique illimité » est livrée : la
> troncature à 30 jours et le double store ont disparu (audit P1-2). Reste le
> journal d'événements lui-même.

### Le constat

L'app persiste des **totaux journaliers** (`HistoryEntry` : date, amountMl, targetMl),
dans deux fichiers JSON réécrits intégralement à chaque ajout (voir
[P2-2](AUDIT_TECHNIQUE.md#p2-2---hold-to-add---20-hz--2-écritures-disque--reprogrammation-des-notifications--sync-widget)).
Toute l'information intra-journalière est perdue.

Or elle est **déjà collectée** : `undoStack` est un `[(amount, timestamp)]`
(`HydrationManager.swift:204`), alimenté à chaque `addWater`. Le `timestamp` y est
écrit puis jamais lu — `undo()` ne se sert que d'`amount`. L'app jette donc à chaque
fois exactement la donnée qui lui manque partout ailleurs.

### Le changement

Stocker un **événement par prise** (`id`, `date`, `amountMl`, plus tard le type de
boisson) plutôt qu'un total par jour, dans **SwiftData** (disponible dès macOS 14,
cible actuelle 15.1) ou SQLite via GRDB. Le total du jour devient une agrégation, pas
une donnée.

### Ce que ça débloque

| Débloque | Pourquoi c'est impossible aujourd'hui |
|---|---|
| **F17** — journal du jour, suppression à l'unité | Il n'existe aucune trace individuelle persistée |
| **F6** — rappels adaptatifs | Décider d'insister suppose de savoir *quand* on a bu, pas seulement combien |
| Statistiques par heure | « Vous ne buvez rien entre 14 h et 17 h » demande l'heure de chaque prise |
| **F11** — iCloud sans conflit | Deux Macs hors ligne doivent **additionner** leurs ajouts ; avec un total, le dernier écrase l'autre |

S'y ajoutent les bénéfices déjà listés : écritures incrémentales et transactionnelles
(fin du risque de JSON tronqué, cf.
[P3-3](AUDIT_TECHNIQUE.md#p3-3--écritures-disque-non-atomiques-et-échecs-silencieux)),
et un historique complet au lieu du plafond actuel à 30 jours — qui **détruit** les
données au-delà (`HydrationManager.swift:611`) au lieu de les archiver.

### Précautions

Migration one-shot depuis les JSON existants, testée sur un profil réel, avec
sauvegarde des anciens fichiers. Les journées déjà archivées n'ont pas d'événements :
les représenter par un événement unique daté à midi, explicitement marqué comme
agrégé, plutôt que d'inventer une répartition.

Le format d'événement doit être arrêté **avant** F4 (export) et F9 (types de
boissons) : les deux écrivent dans ce schéma, et le changer après coup coûte une
seconde migration.

---

## F17 — Journal du jour + suppression à l'unité ⭐⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Liste repliable dans le popover, suppression annulable par ⌘Z. « Reset my day » est lui aussi annulable.

**Une lacune de base pour un tracker**, et la donnée existe déjà.

Aujourd'hui, l'utilisateur ne peut pas voir ce qu'il a enregistré. Les seules
corrections possibles sont ⌘Z (dernière entrée seulement) ou « Reset my day », qui
efface toute la journée **sans confirmation** et vide en plus la pile d'undo
(`HydrationManager.swift:480`). Impossible de supprimer la prise de 14 h en gardant le
reste, ni même de vérifier qu'on a bien compté le verre de midi.

Une liste dans le popover suffit :

```
14:32   +25 cl   ×
11:05   +50 cl   ×
 9:14   +25 cl   ×
```

**Ce qui rend ça facile :** `undoStack` stocke déjà `(amount, timestamp)`
(`HydrationManager.swift:204`) — l'horodatage y est écrit à chaque ajout et **n'est
jamais lu**. Il ne manque que la persistance (F5) pour que la liste survive au
redémarrage, et un `remove(entry:)` sur le manager.

À faire au passage : la confirmation manquante sur « Reset my day », qui devient moins
critique une fois la suppression fine disponible, mais reste un clic destructif.

---

## F6 — Rappels intelligents ⭐⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Points 1, 2, 4 et 6 : plage active, silence écran en veille ou session verrouillée, cadence adaptative (un tiers plus rapide en retard, plancher de 15 min), arrêt une fois l'objectif atteint, célébration. `ReminderPlanner` est pur et testé. Restent la détection de visio (3) et le résumé hebdomadaire (5).

Le système actuel est un intervalle fixe qui se réarme à chaque ajout — il notifie à
3 h du matin comme à 15 h.

**Améliorations, par ordre de valeur :**

1. **Plage horaire active** (« rappels entre 8 h et 20 h ») — le manque le plus
   évident, et le plus simple.
2. **Silence sur Mac inactif ou verrouillé** : inutile de rappeler quelqu'un qui
   n'est pas là. `CGEventSource.secondsSinceLastEventType` ou
   `NSWorkspace.screensDidSleepNotification`.
3. **Silence pendant une visio** : détecter la caméra ou le micro actifs.
4. **Cadence adaptative** : comparer l'avancement réel au prorata de la journée. À
   16 h avec 30 % de l'objectif, le rappel devient plus insistant ; à 100 %, il
   s'arrête. Une version simple tient avec `currentMl` et `targetMl` ; une version
   qui tient compte du *rythme* (trois verres d'affilée à midi puis plus rien) suppose
   le journal d'événements de F5. C'est aussi le calcul qui alimente F18.
5. **Résumé hebdomadaire** le dimanche soir : série, moyenne, taux de réussite —
   tout est déjà calculé dans `HydrationManager`.
6. **Célébration de l'objectif** : une notification unique quand la barre est
   franchie, avec la série en cours.

Le point 4 est celui qui différencie l'app d'un simple minuteur.

---

## F7 — Accessibilité ⭐⭐⭐⭐ — 🟡 en partie (v2.0)

> **Livré (v2.0).** Coche « objectif atteint » (non chromatique), « Réduire les animations », VoiceOver sur l'icône de la barre de menu, le bouton « Hold to Add » et les presets. Reste : les tailles de police dynamiques.

Aucun `accessibilityLabel` dans le projet. Quelques points concrets :

- **VoiceOver** : l'icône de la barre de menu et l'anneau de progression n'annoncent
  rien d'exploitable. Un `accessibilityLabel` du type « Hydratation : 72 %,
  1,45 litre sur 2 » change tout.
- **Daltonisme** : la sémantique repose entièrement sur bleu → vert
  (`ProgressRingView.swift:27-41`), les deux couleurs les plus confondues en
  deutéranopie. Ajouter un indicateur non chromatique (coche, épaisseur, motif).
- **`accessibilityReduceMotion`** : l'animation de l'anneau et le pulse proposé en
  F1 doivent la respecter.
- **Navigation clavier** dans le popover : aujourd'hui tout se fait à la souris.
- **Tailles de police système** : les tailles sont codées en dur
  (`.font(.system(size: 13))` partout) plutôt que dérivées des styles dynamiques.

C'est peu coûteux, rarement fait, et ça élargit réellement le public.

---

## F8 — Onboarding au premier lancement ⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** Trois écrans (objectif, presets, rappels). L'autorisation des notifications n'est plus demandée au lancement mais à l'activation des rappels, et un refus s'affiche.

Au premier lancement, l'app apparaît dans la barre de menu avec un objectif de 2 000 ml
et des presets arbitraires, sans explication, et demande l'autorisation de
notification d'emblée (`HydroBarApp.swift:147`) — au pire moment, avant que
l'utilisateur ait compris à quoi elle sert.

Trois écrans suffisent :
1. Unité + objectif quotidien (avec une suggestion basée sur le poids, optionnelle).
2. Presets et raccourcis clavier.
3. Rappels — **c'est là** qu'on demande l'autorisation de notification, en expliquant
   pourquoi, + lancement au démarrage (F3).

Un refus d'autorisation doit être visible et rattrapable depuis les réglages, pas
silencieux comme aujourd'hui.

---

## F19 — Snooze des rappels ⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** 1 heure, jusqu'à ce soir, jusqu'à demain — alignés sur la plage active. Depuis la notification, le menu contextuel et les réglages.

Le mode Ne pas déranger est **binaire** : activé ou non. Il manque le cas le plus
courant — « pas maintenant ». Sans snooze, l'utilisateur en réunion désactive les
rappels et oublie de les réactiver : l'app se tait pour de bon, sans que personne ne
l'ait décidé.

Trois options suffisent, depuis la notification elle-même (une
`UNNotificationAction`, le mécanisme est déjà en place pour « Drink a glass ») et
depuis le menu contextuel :

- **1 heure** ;
- **jusqu'à ce soir** ;
- **jusqu'à demain**.

Afficher l'échéance dans les réglages (« rappels en pause jusqu'à 15 h 30 ») pour que
l'état soit toujours visible et annulable — c'est précisément ce qui manque au DnD
actuel.

---

## F20 — Raccourcis globaux au-delà des presets ⭐⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** `HotkeyAction` (preset, annuler, ouvrir le popover) ; clés de sauvegarde des presets inchangées, donc aucune migration.

`GlobalHotkeyManager.registerShortcut(for presetIndex:)` ne sait binder **que** des
presets, et `triggerPreset` n'appelle qu'`addWater`
(`GlobalHotkeyManager.swift:165` et `:360`). Annuler, ouvrir le popover ou ouvrir les
statistiques n'ont aucun raccourci global — alors que l'app est entièrement pensée
pour le clavier, et que ces trois actions sont **déjà** exposées par le schéma d'URL
(`hydrobar://undo`, `open`, `open/stats`).

Généraliser l'enregistrement d'un `presetIndex` vers une action typée :

```swift
enum HotkeyAction: Codable, Hashable {
    case preset(index: Int)
    case undo
    case open(ViewType)
}
```

La clé de persistance `shortcut_preset_<index>` devient `shortcut_<action>`, avec une
migration one-shot des raccourcis existants. `DeepLinkAction` couvre déjà exactement
ce vocabulaire : les deux peuvent partager le même exécuteur plutôt que d'avoir chacun
le sien.

---

## F9 — Types de boissons ⭐⭐⭐ — ✅ livré (2.1)

> **Livré (2.1, sous-projet 2).** Voir `docs/superpowers/specs/2026-12-13-synchro-boissons-design.md` : 8 boissons intégrées et des boissons perso, coefficient figé dans chaque prise (pas d'alcool ni de coefficient négatif), synchro CloudKit (CKSyncEngine) entre iPhone et Mac, gratuite.

Tout ne s'équivaut pas : le café est diurétique, le thé compte partiellement, l'alcool
déshydrate. Un coefficient d'hydratation par type (eau 1,0 / thé 0,9 / café 0,8 /
soda 0,6 / alcool −0,5) rend le suivi crédible.

Impose de stocker le type par entrée → dépend de F5. Garder l'eau par défaut en un
clic : l'ajout d'une friction pour chaque verre tuerait l'usage principal.

---

## F10 — Widget et contrôles Control Center ⭐⭐⭐

> **Avancement (revue n°3).** Cause du retrait identifiée et corrigée :
> l'entitlement App Group de l'extension était vide, le widget ne voyait donc
> jamais les données de l'app (audit R3-3). Presets réels, timeline jusqu'à minuit
> et synchronisation par notification Darwin sont livrés (`b2de51b`). Reste le
> `ControlWidget`, et un test sur un Mac signé avec le Team ID.

Le widget est **déjà écrit** (`HydroBarWidget/`, 285 lignes, familles small et medium,
boutons interactifs via App Intents) mais retiré de la v1.2 (commit `0b2f096`).
Avant de le réactiver, traiter
[P0-6](AUDIT_TECHNIQUE.md#p0-6--cible-de-déploiement-du-widget--macos-262) (cible
macOS 26.2 contre 15.1 pour l'app) et **identifier la vraie cause du retrait** : la
piste « App Group non partagé » de l'audit initial s'est révélée fausse (voir
[P0-4](AUDIT_TECHNIQUE.md#p0-4--app-non-sandboxée--widget-sandboxé--constat-erroné)).

À ajouter ensuite :
- **presets réels de l'utilisateur** au lieu de `[200, 500, 750]` codés en dur
  (`HydroBarWidget.swift:88`) — il faut les transporter dans `HydrationSnapshot` ;
- **politique de timeline** : `.never` (`HydroBarWidget.swift:29`) fige le widget si
  l'app est quittée ; passer à `.after(prochain minuit)` pour que le reset quotidien
  se voie ;
- **`ControlWidget`** (Centre de contrôle / bouton Action) : « ajouter un verre »
  accessible partout, sans ouvrir l'app.

---

## F11 — Synchronisation iCloud ⭐⭐⭐ — ✅ livré (2.1)

> **Livré (2.1, sous-projet 2).** Voir `docs/superpowers/specs/2026-12-13-synchro-boissons-design.md` : 8 boissons intégrées et des boissons perso, coefficient figé dans chaque prise (pas d'alcool ni de coefficient négatif), synchro CloudKit (CKSyncEngine) entre iPhone et Mac, gratuite.

Présent dans la roadmap du README. Pertinent pour un utilisateur ayant un Mac fixe et
un portable.

- **Léger** : `NSUbiquitousKeyValueStore` pour l'état du jour + les réglages (1 Mo max,
  gratuit, simple).
- **Complet** : CloudKit avec SwiftData (F5) pour tout l'historique.

**Difficulté réelle : la résolution de conflits.** Deux Macs qui ajoutent chacun un
verre hors ligne doivent aboutir à la somme, pas à « le dernier écrase ». Cela impose
de stocker des **événements** (« +250 ml à 14 h 32 ») plutôt qu'un total — un
changement de modèle qu'il vaut mieux acter dès F5 que rétrofitter ensuite.

---

## F12 — Mises à jour automatiques (Sparkle) ⭐⭐⭐

Le flux actuel s'arrête à mi-chemin : `GitHubUpdateChecker` détecte une nouvelle
version, puis **ouvre une page web** et laisse l'utilisateur télécharger, monter le
DMG, glisser l'app, et contourner Gatekeeper. Résultat prévisible : la plupart des
utilisateurs restent sur leur version.

[`src/HydroBar/UPDATES_STRATEGY.md`](../src/HydroBar/UPDATES_STRATEGY.md) recommande
déjà Sparkle. Ajouter : appcast XML publié via GitHub Releases, signature EdDSA,
vérification au lancement (une fois par jour, pas plus).

**Prérequis strict** :
[P3-6](AUDIT_TECHNIQUE.md#p3-6--distribution--signature-ad-hoc-pas-de-notarisation).
Sparkle installant des binaires signés, une app ad-hoc ne peut pas se mettre à jour
proprement.

---

## F13 — Distribution Homebrew ⭐⭐

```bash
brew install --cask hydrobar
```

Installation, mise à jour et désinstallation gérées, et une visibilité réelle auprès
du public développeur macOS — qui est exactement la cible d'une app à raccourcis
globaux et extension Raycast. Un cask ne demande qu'un fichier Ruby et une PR sur
`homebrew-cask`, mais **exige une app notarisée** (P3-6).

---

## F21 — Suggestion d'objectif ⭐⭐ — ✅ livré (v2.0)

> **Livré (v2.0).** ~30 ml/kg, arrondi aux 50 ml, borné, livres selon la locale ; le poids n'est pas stocké.

Rien n'aide à choisir 2 000 ml plutôt que 3 000. L'objectif par défaut est posé une
fois et, faute de repère, il reste souvent en place à vie — y compris s'il est
franchement inadapté.

Une suggestion à l'onboarding (F8), sur une base simple et explicable (~30 ml par kilo
de poids corporel), affichée comme **proposition modifiable** et jamais imposée. Le
poids n'a pas besoin d'être stocké : il sert au calcul, puis on ne garde que
l'objectif.

Deux garde-fous : rester sous les bornes de `HydrationLimits.goal`, et ne pas
présenter le résultat comme une recommandation médicale — les besoins réels dépendent
de l'activité, du climat et de l'alimentation.

---

## F14 — Interactions dans la barre de menu ⭐⭐ — 🟡 en partie (v2.0)

> **Livré (v2.0).** ⌥-clic sur l'icône (premier preset) et info-bulle de progression. Restent la molette, le glisser-déposer et les styles d'icône supplémentaires.

L'icône ne répond aujourd'hui qu'au clic gauche (popover) et au clic droit (menu).

- **Molette** sur l'icône → ajuster la quantité sans ouvrir le popover.
- **Alt+clic** → ajouter le preset n° 1 directement.
- **Glisser-déposer** d'un nombre sur l'icône → ajouter cette quantité.
- **Styles d'icône supplémentaires** : goutte remplie proportionnellement, verre qui
  se vide, ou texte compact « 1,4/2 L ».

Attendre [P2-1](AUDIT_TECHNIQUE.md#p2-1--licône-de-la-barre-de-menu-est-reconstruite-deux-fois-par-seconde) :
ajouter des interactions à une vue reconstruite deux fois par seconde multiplierait le
problème.

---

## F15 — Plugin Stream Deck ⭐⭐

`Resources/stream-deck.png` est déjà dans le dépôt — l'intention existait. Un plugin
Stream Deck avec trois boutons de preset, un bouton undo et un affichage en direct du
pourcentage sur la touche.

Devient quasi gratuit une fois F1 livré : le plugin se contente d'ouvrir des URLs
`hydrobar://`, exactement comme l'extension Raycast.

---

## F16 — Fenêtre tableau de bord ⭐⭐

> **Livré en local (sous-projet 3, 14 décembre 2026), sans fenêtre.** Voir `docs/superpowers/specs/2026-12-14-tableau-de-bord-design.md`. La vue Statistiques du popover devient un tableau de bord : périodes de 7 jours à 1 an avec comparaison à la période précédente, filtres par boisson et par jour de la semaine, carte Volume, calendrier de régularité, détail d'un jour où l'on ajoute ou supprime une prise (avec Annuler). Antoine a écarté la fenêtre dédiée : elle dégraderait l'expérience. Le même tableau de bord est la deuxième page de l'app iPhone.

> **Avancement (v2.0).** L'édition rétroactive, « manque à part entière », est livrée sans attendre la fenêtre : « Add an Earlier Drink… » dans le journal du jour.

Le popover est contraint à 320 px de large et sa hauteur est calculée à la main via un
`PreferenceKey` et un rappel vers l'`AppDelegate`
(`MainView.swift:211-230`) — un mécanisme fragile. Une vraie fenêtre, ouvrable depuis
le menu contextuel, permettrait :

- des graphiques lisibles sur 3, 6 et 12 mois ;
- des filtres (plage de dates, jours de la semaine, types de boissons) — l'item
  « Advanced statistics filters » de la roadmap du README ;
- l'export (F4) et l'édition rétroactive (« j'ai oublié de noter hier »).

L'édition rétroactive est d'ailleurs un manque à part entière : aujourd'hui, une
journée passée est figée.

---

## Séquencement suggéré

**v1.3 — « Ça marche enfin »** (~1 semaine)
~~`F1`~~ ✅ + ~~`F3`~~ ✅ + ~~`F18`~~ ✅ + lot 1 de l'audit (~~P0-2~~, P0-5, P0-6,
P3-3, ~~P3-8~~, code mort).
→ L'intégration Raycast fonctionne, l'app démarre toute seule, l'anneau cesse de
mentir le matin. **Reste** : P0-5, P0-6, P3-3 (écritures atomiques) et le code mort.

> **Mise à jour (v2.0).** Les versions intermédiaires ont été regroupées en une
> seule v2.0, qui livre F2, F4, F5, F6, F8, F17, F19, F20 et F21, une partie de
> F7, F14 et F16, et la refonte du design (voir « Pistes pour la v3 »), en plus
> de l'audit soldé. Reste au programme : F9, F10 (Control Center), F11,
> F12-F13 (dès la notarisation), et la suite de F7, F14 et F16.

**v1.4 — « Automatisable »** (~1 semaine)
`F2` + `F20` + lots 3 et 4 de l'audit (tests, CI, refactor `@Observable`).
→ Shortcuts, Spotlight, Siri, Focus Filters, et des raccourcis globaux qui ne se
limitent plus aux presets. Et surtout : une base refactorisée avec un filet de tests,
avant que le code ne grossisse davantage.

**v1.5 — « Mes données »** (~2 semaines)
`F5` d'abord, puis `F17` + `F4` + `F6` + `F19`.
→ Le journal d'événements conditionne les trois suivantes : le faire en premier, et
arrêter le format avant d'écrire l'export.

**v1.6 — « Partout »** (~1,5 semaine)
`F10` + `F12` + `F13` + P3-6 (notarisation).
→ Widget réellement fonctionnel, mise à jour en un clic, `brew install`.

**Ensuite, selon l'envie** : `F7` (accessibilité — à remonter si le public s'élargit),
`F8` et `F21` ensemble, `F9`, `F11`, `F14`, `F15`, `F16`.

---

## Pistes pour la v3 — design et micro-animations

> **Livré en v2.0.** Jetons de design (`Theme.swift`), icône de barre de menu
> monochrome, toutes les micro-animations du tableau ci-dessous, fenêtre de
> réglages à onglets, Liquid Glass sur les presets (macOS 26). Restent : le
> dimensionnement automatique du popover, les tailles de texte dynamiques
> (les jetons en sont le prérequis) et les pistes produit.

> Exploration d'octobre 2026, pendant la v2. Un prototype interactif rejoue chaque
> micro-animation proposée et la compare au comportement actuel (lien partagé
> séparément : c'est une page privée, pas un fichier du dépôt).

**Constats de la relecture du design**

- L'icône de la barre de menu est en couleur (bleu, vert). macOS attend des icônes
  *template* monochromes qui suivent la couleur de la barre de menu.
- 127 tailles de police et une vingtaine de couleurs sont écrites en dur : pas de
  système de design, pas de tailles de texte dynamiques.
- Douze sections de réglages s'empilent dans un popover de 320 px.
- La hauteur du popover est mesurée à la main (`PreferenceKey` → `AppDelegate`).
- Hormis le remplissage de l'anneau, aucune animation ne signale une action.
- Le SDK de la CI est macOS 26.5 : Liquid Glass et le Centre de contrôle sont
  accessibles derrière `#available(macOS 26, *)`.

**Micro-animations** — chacune dit quelque chose, aucune ne boucle, toutes se
réduisent à un fondu avec « Réduire les animations ».

| Animation | Ce qu'elle signale | API SwiftUI | Effort |
|---|---|---|---|
| Compteur qui roule | La prise vient d'être comptée | `.contentTransition(.numericText())` | Petit |
| Goutte qui rejoint l'anneau | Le geste et son effet sont liés | `KeyframeAnimator` | Moyen |
| Anneau à ressort + second tour au-delà de 100 % | 130 % ne ressemble plus à 100 % | `.spring`, deuxième `Circle` | Petit |
| « Hold to Add » qui se remplit comme un verre | Quand relâcher | `TimelineView`, `Canvas` | Moyen |
| Objectif atteint : coche, éclaboussure, haptique | Le moment à récompenser | `PhaseAnimator`, `NSHapticFeedbackManager` | Moyen |
| Rebond de l'icône + étiquette « +20 cl » | Ajout hors popover (raccourci, ⌥-clic, Raccourcis) | `.symbolEffect(.bounce)`, `NSPanel` | Moyen |
| Repère d'allure qui pulse trois fois | Le retard, sans lire la légende | `.symbolEffect(.pulse)` | Petit |
| Journal qui glisse et se replie | Insertion et suppression | `.transition(.move(edge: .top))` | Petit |
| Pastille de rappel : deux battements puis immobile | Un rappel, sans clignoter | `.symbolEffect(.bounce, value:)` | Petit |

**Design de l'app**

- Icône de barre de menu *template*, la couleur restant une option.
- `Theme.swift` : couleurs sémantiques, échelle typographique sur `Font.TextStyle`,
  espacements et rayons — prérequis des tailles de texte dynamiques (F7).
- Réglages dans une fenêtre native (⌘,) à onglets : Général, Rappels,
  Raccourcis, Données, Intégrations.
- Liquid Glass sur macOS 26 pour l'en-tête, les presets et le bouton d'ajout.
- `NSHostingController.sizingOptions = .preferredContentSize` à la place du calcul
  manuel de la hauteur du popover.

> **Livré en v2.0 également** : presets appris, mode gourde, objectif par jour
> de la semaine, vue sur l'année, bilan du mois partageable, filtre de
> Concentration, bouton du Centre de contrôle (F10), bilan hebdomadaire (F6.5),
> popover qui se dimensionne seul.
>
> **Puis** : jours travaillés et jours off (plage, cadence, objectif propres ;
> jour off ponctuel, congés, type de journée fixé par une Concentration ou un
> raccourci) ; notifications actionnables (presets, quantité libre, niveaux de
> la gourde) et informatives (progression, retard, dernier appel du soir), un
> seul rappel visible à la fois ; rappels suspendus pendant un appel (micro ou
> caméra utilisés, sans autorisation). Plutôt que le calendrier, qui demandait
> un accès à EventKit, c'est l'appel lui-même qui est détecté. Reste : captures
> de référence en CI.

**Produit** : presets appris des quantités les plus bues, mode gourde
(un quart, la moitié, finie), objectif par jour de la semaine, heatmap sur un an,
bilan du mois partageable en image, rappels qui évitent les réunions du
calendrier, Focus Filter, bouton dans le Centre de contrôle, captures de
référence en CI.

---

## Ce que je ne recommande pas

Par symétrie, quelques idées séduisantes qui coûteraient plus qu'elles ne rapportent
à ce stade :

- **Gamification poussée** (badges, niveaux, classements). La série de jours suffit et
  fonctionne déjà bien. Le reste transformerait un utilitaire discret en application
  qui réclame de l'attention — l'inverse de ce que fait HydroBar.
- **Compte utilisateur / backend**. Les données d'hydratation n'ont aucune raison de
  quitter la machine ; c'est aussi un argument de confidentialité que le README met
  déjà en avant. iCloud (F11) couvre le besoin réel de synchronisation.
- **Objectif adaptatif selon la météo ou l'activité.** Séduisant sur le papier,
  mais cela suppose une API externe, une géolocalisation et des permissions — pour un
  gain d'exactitude marginal face à un objectif fixe bien choisi.
  - *Révisé le 14 décembre 2026 : fait sur iPhone, sous forme de proposition à accepter (sport, chaleur), jamais automatique, désactivé pour un profil médical — voir `docs/superpowers/specs/2026-12-14-sante-programmes-defis-design.md`.*
- **App iOS compagnon.** *Décision d'octobre 2026 : hors périmètre pour
  l'instant.* Effort considérable (nouveau target, nouvelle UI, App Store,
  synchronisation) pour une app dont la valeur tient à la barre de menu.
  - *Révisé le 13 décembre 2026 : l'app iPhone est lancée, Apple Santé inclus — voir `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md`.*
  - *Phase 1 (iPhone) livrée en local le 13 décembre 2026 : app, widgets d'accueil et d'écran verrouillé, commande du Centre de contrôle, rappels, accueil ; envoi en TestFlight : voir [`TESTFLIGHT_IOS.md`](TESTFLIGHT_IOS.md).*
  - *Sous-projet 1 (l'app iPhone aux couleurs du site) livré en local le 13 décembre 2026.*
  - *Finitions de ce lot faites : jetons, plaque unique, fichiers allégés, finitions de l'anneau et du mouvement, de l'accueil, des réglages et des widgets, pluriels.*
  - *À venir, dans l'ordre :*
    1. *données (CKSyncEngine, types de boissons) ;*
    2. *tableau de bord — livré en local le 14 décembre 2026 (sous-projet 3) : popover Mac et deuxième page iPhone, sans fenêtre Mac ;*
    3. *Santé, objectif adaptatif (activité, météo), programmes, défis calmes — livrés en local le 14 décembre 2026 (sous-projet 4) ; la série avec gels est sur la branche ios-gamification ;*
    4. *Apple Watch, Live Activity / Dynamic Island, bouton Action ;*
    5. *mascotte.*
  - *Reporté en 1.1 : rappels par lieu, guide NFC, corrélations.*
  - *L'app reste gratuite ; la synchronisation sort gratuite en v1 derrière un interrupteur d'entitlement ; Rive est reporté, les visuels sont natifs.*
  - *Gamification, tranche 1 (« série calme ») livrée en local le 13 décembre 2026 : régularité à 50 % de l'objectif, jours de grâce, pauses déclarées, médaillons de jalon, note de sécurité, widgets et Mac alignés. Hors périmètre, à venir selon la [spécification](superpowers/specs/2026-12-13-gamification-serie-calme-design.md) § 10 : synchronisation et export des pauses (sous-projet 2), objectifs adaptatifs, programmes et défis (sous-projet 4), Watch et Live Activities (sous-projet 5), mascotte (sous-projet 6) ; puis seuil de série réglable, séries partagées, médaillons de saison, partage sur Mac.*
  - *Mini-accueil « Qu'est-ce qui vous amène ? » livré en local le 13 décembre 2026 : 5 raisons en première étape de l'accueil (iPhone et Mac), suggestion d'objectif ajustée (+ 500 ml pour le sport ou la chaleur, à faire valider médicalement avec les seuils de la note de sécurité ; aucune suggestion pour un avis médical), série masquée pour « juste voir », phrase de rappel dans la feuille Série, sous le médaillon et dans les Réglages, carte unique sur Aujourd'hui pour les iPhone déjà installés. Voir la [spécification](superpowers/specs/2026-12-13-onboarding-pourquoi-design.md).*
  - *Modèle économique livré en local le 16 décembre 2026 : HydroBar devient gratuit partout, avec un pack Soutien optionnel à prix libre (2,99 / 4,99 / 9,99 €, achat unique, Partage familial) qui ne débloque que du cosmétique : 5 couleurs d'anneau, 3 fonds d'écran et 4 icônes d'app sur iPhone, 2 styles de barre de menus sur Mac, widget coloré. Une seule mention calme après 7 jours réguliers. Les anciens acheteurs à 1,99 € ont le pack d'office ; le DMG a tout débloqué. Voir la [spécification](superpowers/specs/2026-12-16-pack-soutien-design.md).*
- **Traduction dans davantage de langues.** Les 9 langues annoncées sont
  désormais complètes (voir
  [P3-5](AUDIT_TECHNIQUE.md#p3-5--localisation-incomplète-et-changement-de-langue-par-redémarrage)) ;
  chaque nouvelle langue alourdit chaque future chaîne. À n'ajouter qu'à la demande.
