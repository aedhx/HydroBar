# HydroBar pour iPhone — design

> Validé le 13 décembre 2026, section par section. Sortie visée : **~15 janvier 2027**.
> Ce document annule la décision d'octobre 2026 « iOS hors périmètre »
> (`AUDIT_TECHNIQUE.md` revue n°3, `BACKLOG.md`, `ROADMAP_FONCTIONNALITES.md`) :
> ces trois documents sont à mettre à jour en phase 0.

## 1. Décisions produit

| Sujet | Décision |
|---|---|
| Plateforme | App iPhone native SwiftUI, **iOS 18 minimum** (pendant de macOS 15.1, requis par la commande du Centre de contrôle). Pas d'iPad dédié, pas d'Apple Watch en v1. |
| Fiche App Store | **Achat universel** : l'app iPhone rejoint la fiche Mac existante, même bundle ID `com.adxcool.HydroBar`. Irréversible. |
| Modèle | **Gratuit au téléchargement** sur Mac et iPhone + **HydroBar+**, achat définitif unique (non-consumable) `com.adxcool.HydroBar.plus` à **4,99 €**, partage familial activé. Jamais d'abonnement, jamais d'écran d'achat imposé. |
| Gratuit | Tout ce qui existe aujourd'hui : saisie, anneau, presets, Hold to Add, journal, rappels intelligents (toujours gratuits), jours off, Santé (écriture), widgets, Centre de contrôle, Raccourcis, export / sauvegarde, statistiques des 30 derniers jours. |
| HydroBar+ | **Programmes**, **synchronisation iCloud Mac ↔ iPhone**, **affichage des statistiques au-delà de 30 jours**. L'historique complet est toujours conservé, et l'export CSV / la sauvegarde JSON restent gratuits et complets : on ne prend jamais les données en otage. |
| Acheteurs Mac actuels | Reçoivent HydroBar+ d'office (§ 6). |
| Synchronisation | Dès la v1, avec un **Mac 2.1** qui sort avant l'iPhone. |
| Navigation iPhone | **Un seul écran** comme le popover Mac (maquette A), stats et réglages en feuilles. |
| Retiré de la v1 | Activité en direct (limite système de ~8 h, démarrage impossible sans serveur), lecture de l'eau d'autres apps dans Santé, Apple Watch, boissons / caféine (F9). |
| v1.1 pressentie | Apple Watch, lecture de l'eau d'autres apps, autres scénarios de vie. |

### Concurrence (décembre 2026)

Waterllama (gratuit généreux, abonnement ou achat unique) et WaterMinder
(2,99 $/mois, 14,99 $/an ou 49,99 $ à vie) ont tous deux Apple Watch, widgets et
Santé. Les avis négatifs du marché portent sur **les rappels trop fréquents**, **les
abonnements jugés chers** et **les paywalls agressifs**. Positionnement retenu :
rappels intelligents (allure, jours off, dernier rappel, silence une fois
l'objectif atteint), un prix une fois, pas de compte, pas de mascotte.

### Fonctions Mac sur iPhone

- **Reprises** : presets (qui apprennent), Hold to Add, anneau avec repère
  d'allure, journal du jour avec annulation, prise oubliée, rappels avec actions
  (presets, « Autre quantité » avec saisie, snooze), jours de travail / jours
  off / congés, filtre de concentration, dernier rappel, célébration, mode gourde,
  objectif par jour de semaine, statistiques (moyennes, série, récap mensuel
  partageable, année, heures), Raccourcis / Siri / Spotlight, export CSV,
  sauvegarde JSON, 9 langues.
- **Sans équivalent iOS** : barre de menu, raccourcis clavier globaux, Option-clic,
  lancement au démarrage, vérification GitHub, **pause pendant les appels** (les
  rappels étant programmés à l'avance, iOS ne permet pas de les retenir ; le
  filtre de concentration couvre l'essentiel).

## 2. Architecture

```
src/HydroBar/
├── HydroBarCore/      dossier synchronisé partagé — Foundation, Combine, UserNotifications, os
├── HydroBarUI/        dossier synchronisé partagé — SwiftUI
├── HydroBarServices/  dossier synchronisé partagé — CloudKit (synchro), StoreKit (droits)
├── HydroBarShared/    dossier synchronisé partagé — HydrationManager (SwiftUI, WidgetKit), Localizable.xcstrings (phase 1)
├── HydroBarIntents/   dossier synchronisé partagé — App Intents
├── HydroBar/          app Mac (coquille Mac)
├── HydroBarWidget/    widget Mac, compilé aussi par le widget iOS (familles d'écran verrouillé sous `#if os(iOS)`)
└── HydroBariOS/       app iPhone (phase 1)
```

> **Révisé le 13 décembre (plan de phase 0)** : des dossiers synchronisés partagés entre cibles plutôt qu'un package Swift. Un package aurait imposé `public` sur des centaines de déclarations et cassé l'extraction automatique des chaînes vers `Localizable.xcstrings` ; les tests gardent `@testable import HydroBar`. La pureté de Core est vérifiée en CI par `src/scripts/check-core-imports.sh` (imports autorisés : Foundation, Combine, UserNotifications, os) et par `src/scripts/check-core-standalone.sh` (Core compile seul, pour macOS et pour iOS). Les vues partagées rejoignent `HydroBarUI` en phase 1 ; seul `Theme` y est dès la phase 0. **Core reste pur** : le code partagé qui dépend d'un framework (CloudKit, StoreKit, App Intents) vit dans des dossiers synchronisés frères, compilés par les cibles des deux plateformes ; Core ne garde que les modèles purs et les protocoles qu'ils implémentent (la synchro est « derrière un protocole simulable »).

> **Écarts de la phase 1** (révisé le 13 décembre 2026) :
>
> 1. **`HydroBarShared/`**, que cette section ne listait pas : `HydrationManager` dépend de SwiftUI (`@AppStorage`) et de WidgetKit, il ne peut pas aller dans Core. Le partager tel quel (avec quelques `#if os(macOS)`) est la seule voie tenable en cinq jours ; le découper davantage reste possible plus tard.
> 2. **Pas de dossier `HydroBariOSWidget/`** : le widget iOS compile le dossier `HydroBarWidget/` du Mac (mêmes vues, même intent, même `Info.plist`), avec les familles d'écran verrouillé derrière `#if os(iOS)`. Seul son fichier de droits est propre (`src/HydroBar/HydroBariOSWidgetExtension.entitlements`).
> 3. **Reportés hors phase 1** : liens `hydrobar://` sur iPhone, choix de la langue dans l'app (iOS le fait dans Réglages › HydroBar), raccourcis clavier, pause pendant les appels, filtre « mode Concentration » par `INFocusStatusCenter` (le filtre App Intents, lui, est partagé). Le widget rectangulaire affiche quantité et objectif, sans l'allure (absente de l'instantané du widget).
> 4. **Reportés en phase 4 (finitions)** : Dynamic Type pour les vues partagées (leurs polices fixes viennent de `Theme.Font`) et tests unitaires exécutés sur simulateur iOS (la CI compile l'app iPhone ; les tests de la logique partagée tournent sur Mac).
> 5. **Prises ajoutées depuis un widget ou le Centre de contrôle** : l'intent du widget note chaque tap avec sa quantité et son heure (une clé App Group par tap, sans relecture, donc sans tap perdu). Sur iPhone, ces prises sont appliquées au prochain retour au premier plan ou au prochain rafraîchissement en arrière-plan, pas instantanément, mais chacune garde l'heure de son tap : un verre ajouté à 23 h 30 et lu le lendemain matin compte pour la veille. Le Mac, qui les applique aussitôt, suit le même chemin.

**HydroBarCore** reçoit les fichiers déjà indépendants d'AppKit : `IntakeLog`,
`IntakeLogStore`, `DayPlan`, `ReminderPlanner`, `ReminderContent`,
`ReminderSnooze`, `HydrationPace`, `HydrationStats`, `GoalPlanning`,
`GoalSuggestion`, `Bottle`, `DeepLink` (parseur), `DataPortability` ; plus la
nouveauté `Programmes` (modèles purs). Les App Intents rejoignent `HydroBarIntents`,
le moteur de synchro CloudKit `HydroBarServices/Sync`, et `Entitlements` (droits
HydroBar+, StoreKit) `HydroBarServices/Entitlements`.

**HydroBarUI** reçoit : `ProgressRingView`, `BottleView`, `TodayLogView`,
`StatsComponents`, `HourlyPatternView`, `YearAndMonthViews`, `PastDrinkForm`,
`ValidatedNumberField`, `Theme`. `Theme.Glass` remplace ses `NSColor` dynamiques
par des couleurs SwiftUI adaptatives valables sur les deux plateformes.

**Découpage de `HydrationManager` (1 322 lignes)** :

- `HydrationStore` (Core) — état du jour, ajout / retrait / restauration,
  persistance, objectifs du jour, émission des changements vers la synchro.
  Horloge et calendrier injectés : clôt la seconde moitié de **P3-1**.
- `ReminderSchedule` (Core, pur, déjà extrait) — le choix des rappels, à partir de
  `ReminderPlanner`. La programmation via `UNUserNotificationCenter`, les catégories
  et les actions restent dans `HydrationManager+Notifications.swift` côté Mac ; elles
  seront partagées en phase 1.
- Coquille Mac — barre de menu, `GlobalHotkeyManager`, `CallDetector`,
  `FocusModeMonitor`, `LaunchAtLogin`, `GitHubUpdateChecker`, fenêtre de réglages.
- Coquille iOS — cycle de vie, Santé, surveillance des entraînements, StoreKit.

**Règles** : Core n'importe que Foundation, Combine, UserNotifications et os (vérifié par
`check-core-imports.sh` et `check-core-standalone.sh`) ; les tests existants migrent avec leurs fichiers et restent verts ;
**l'extraction précède toute nouveauté** : le Mac sur le nouveau socle doit se
comporter exactement comme la 2.0.2 avant que CloudKit n'arrive.

## 3. Écrans iPhone

**Aujourd'hui** (écran unique)

- Barre du haut : statistiques (gauche), titre « Aujourd'hui », réglages (droite).
- Anneau : pourcentage, quantité / objectif, état d'allure, repère d'allure. En
  mode gourde, la gourde le remplace.
- Ligne du type de jour (« Jour de travail · 8:00–22:00 »).
- Aperçu du journal : 2–3 dernières prises + « Journal du jour (n) ». Balayer
  pour supprimer, bandeau « Annuler » pour restaurer. Prise oubliée depuis le
  journal.
- En bas, sous le pouce : 3 presets, puis « Maintenir pour ajouter » (retour
  haptique à chaque palier, total qui roule).

**Statistiques** (feuille, grande hauteur) : moyennes, série, récap mensuel
partageable en image (`ShareLink`), année, heures. Au-delà de 30 jours sans
HydroBar+ : graphiques visibles mais floutés, une mention « HydroBar+ » discrète.

**Réglages** (feuille, listes iOS) : Hydratation · Rappels · Jours · Programmes ·
Apple Santé · Données (export, sauvegarde, iCloud) · HydroBar+ (achat, restauration).

**Premier lancement** : logique de l'onboarding Mac (unité, objectif, heures,
notifications). Si iCloud contient déjà un historique : « Reprendre ton
historique » et l'onboarding est sauté. Santé est demandée en dernier, refusable.

**Hors de l'app**

- Widgets d'accueil : petit (anneau), moyen (anneau + 3 presets interactifs via
  App Intents).
- Écran verrouillé : circulaire (anneau), rectangulaire (quantité + allure), en ligne.
- Commande du Centre de contrôle : ajoute le premier preset.
- Notifications : mêmes catégories et actions que sur Mac.

**Accessibilité** : Dynamic Type partout (l'anneau reste lisible aux tailles
d'accessibilité), libellés VoiceOver repris du Mac, `Theme.motion` pour Réduire
les animations, 9 langues depuis le String Catalog existant.

## 4. Synchronisation, Santé, données

**Principe** : chaque appareil garde `intakeLog.json` comme **source de vérité**.
CloudKit (base privée de l'utilisateur) n'est qu'un transport. Synchro réservée à
HydroBar+, activable dans Réglages › Données.

| Donnée | Représentation CloudKit | Conflit |
|---|---|---|
| `IntakeEvent` (y compris `isAggregate`) | un `CKRecord` par prise, `recordName` = `UUID` | aucun : les prises s'additionnent |
| Suppression | pierre tombale (`UUID`, date) ; `IntakeLog` gagne `deletedIDs` | la suppression gagne toujours (sinon `merge` ressusciterait la prise) |
| `dailyGoals` | un `CKRecord` par jour (`yyyy-MM-dd`) | dernier écrit gagne |
| Réglages partagés (presets, objectifs, heures, jours, unité, programmes) | `NSUbiquitousKeyValueStore` | dernier écrit gagne |
| Réglages d'appareil (raccourcis clavier, icône de barre de menu, « Rappels sur cet appareil ») | non synchronisés | — |

Les pierres tombales sont conservées sans limite (quelques Ko par an).

**Premier envoi** : le Mac 2.1 fait une sauvegarde JSON automatique, puis envoie
tout l'historique une fois. L'iPhone, au premier lancement, interroge iCloud
avant l'onboarding.

**Rappels sur deux appareils** : réglage par appareil « Rappels sur cet
appareil ». Quand deux appareils sont actifs pour la première fois, HydroBar
demande une fois « Où veux-tu tes rappels ? » (iPhone proposé par défaut). Les
actions de notification restent disponibles partout. Un appareil qui reçoit des
prises par la synchro reprogramme ses rappels.

**Apple Santé (iPhone)**

- Écriture : chaque prise devient un échantillon `dietaryWater` portant
  `HKMetadataKeySyncIdentifier` = `UUID` de la prise. Les prises arrivées du Mac
  sont écrites par l'iPhone, une fois. Supprimer une prise supprime l'échantillon.
- Lecture : entraînements seulement (programmes).
- **Règle App Store 5.1.3** : aucune donnée issue de Santé n'est stockée dans
  iCloud (ni entraînement, ni durée). Seul un objectif du jour modifié par un
  geste explicite de l'utilisateur est synchronisé (§ 5).

**Erreurs** : pas de compte iCloud ou quota plein → mode local, bandeau
explicatif dans Réglages › Données. Synchro coupée → les données locales restent
intactes, rien n'est effacé ni localement ni dans iCloud sans demande explicite.
Santé refusée → tout fonctionne sauf les programmes sportifs.

**Tests** : la fusion se teste sans CloudKit (deux journaux, ajouts et
suppressions croisés, appareil hors ligne, doublons). CloudKit derrière un
protocole simulable.

**À régler avant de brancher la synchro** (relevé de la revue finale de la phase 0) :

- `HydrationStore.add` / `addPast` écrivent l'objectif du jour mais n'émettent que
  `.added` : émettre aussi `.goalChanged` quand l'objectif change réellement.
- `.merged(count:)` ne porte aucune donnée : il doit transporter les prises
  ajoutées et les clés d'objectifs touchées.
- L'annulation restaure les `UUID` d'origine, ce qui contredit « la suppression
  gagne toujours » dès qu'une pierre tombale est envoyée. À trancher : lever la
  pierre tombale avec une date plus récente, ou restaurer sous de nouveaux `UUID`
  (ce qui touche l'identifiant de synchro HealthKit).
- Passer `HydrationManager` et `HydrationStore` en `@MainActor` ensemble, au début
  de la phase 2 ; le délégué de synchro rebondit sur le MainActor.
- Stocker la clé de jour (`IntakeLog.dayKey`) plutôt qu'un instant pour
  `currentDay`, à cause du changement de jour en cas de changement de fuseau.

## 5. Programmes (HydroBar+)

Un programme (Core) = **déclencheur** + **action** (rappel au texte dédié et/ou
ajustement d'objectif). Réglés dans Réglages › Programmes.

1. **Au réveil** — rappel « Un verre d'eau pour commencer la journée » au début
   des heures actives, avec les presets en actions. En option : intent
   « HydroBar : je suis réveillé » pour une automatisation Raccourcis (alarme
   arrêtée / réveil), avec un écran guidé en 3 étapes (l'app ne peut pas créer
   l'automatisation elle-même).
2. **Avant de dormir** — remplace le dernier rappel quand il est actif ;
   « Un dernier verre avant de dormir », 30 à 60 min (réglable) avant la fin des
   heures actives.
3. **Après le sport** (dont longue marche) — `HKObserverQuery` sur les
   entraînements avec livraison en arrière-plan. Seuils : ≥ 20 min ; marche et
   randonnée ≥ 45 min. Rappel « Belle séance de 45 min · bois 40 cl » + action
   « Ajouter 40 cl à l'objectif du jour ». Taux par défaut 500 ml/h (sport),
   250 ml/h (marche), plafond +1 L/jour, réglables. Le délai de livraison n'est
   pas garanti par iOS : on ne promet pas « juste après ».

Sans HydroBar+, la page Programmes décrit les trois programmes et propose l'achat.

## 6. HydroBar+ (StoreKit 2)

- Produit non-consumable unique, partagé Mac / iPhone par l'achat universel.
- Droits = `Transaction.currentEntitlements` **ou** acheteur Mac d'origine.
- **Acheteurs d'origine** : `AppTransaction.originalAppVersion` antérieur à la
  version qui rend l'app gratuite. ⚠️ Comportement à vérifier en achat universel
  quand l'acheteur Mac ouvre l'app sur iPhone (et format de la version, qui
  diffère entre macOS et iOS). Plan B : le Mac écrit un drapeau « acheteur
  d'origine » dans le stockage clé-valeur iCloud, lu par l'iPhone.
- Interface : page HydroBar+ dans les réglages, mentions discrètes aux endroits
  réservés, « Restaurer les achats ». Aucun paywall qui surgit.
- **Ordre de publication imposé** : (1) Mac 2.1 avec la reconnaissance des
  acheteurs, publié pendant que l'app est encore payante ; (2) le jour de la
  sortie iPhone, passage à la gratuité et ouverture de HydroBar+.

## 7. Calendrier

Fermeture d'App Store Connect pendant les fêtes : environ 23–27 décembre (dates
exactes à vérifier).

| Phase | Dates | Contenu | Livrable |
|---|---|---|---|
| 0. Fondations | 14 → 16 déc. | `HydroBarCore` / `HydroBarUI` (dossiers partagés), découpage de `HydrationManager`, tests verts, Mac identique à 2.0.2, docs mises à jour | Mac sur le nouveau socle |
| 1. App iPhone locale | 17 → 22 déc. | Aujourd'hui, stats, réglages, onboarding, rappels, widgets, Centre de contrôle, 9 langues | TestFlight interne avant la fermeture |
| 2. Synchro + HydroBar+ | 28 déc. → 5 janv. | Fusion + pierres tombales, `CKSyncEngine`, réglages iCloud, « Rappels sur cet appareil », StoreKit 2, acheteurs d'origine | **Mac 2.1 soumis ~5 janv.** (encore payant) |
| 3. Santé + programmes | 6 → 9 janv. | Écriture Santé dédupliquée, observation des entraînements, 3 programmes, flou des stats > 30 j | TestFlight externe |
| 4. Finitions | 10 → 12 janv. | Captures, fiche, étiquettes de confidentialité, manifeste, schéma CloudKit en production, site, README | **iPhone soumis le 12 janv.** |
| Sortie | ~15 janv. | iPhone publié, passage à la gratuité, HydroBar+ ouvert | |

**À couper en cas de retard, dans l'ordre** : écran guidé de l'automatisation du
réveil → flou des stats (simple coupure à 30 j) → variantes de widgets de l'écran
verrouillé (garder le circulaire). **Non coupables** : synchronisation,
reconnaissance des acheteurs Mac, déduplication Santé.

## 8. Tests et qualité

- Core : tests existants + fusion / pierres tombales, programmes, droits
  HydroBar+, planificateur avec « Rappels sur cet appareil ».
- CI (`.github/workflows/ci.yml`) : ajout de la compilation iOS et des tests sur
  simulateur.
- Sur appareils via TestFlight : CloudKit à deux appareils dont un hors ligne,
  autorisations Santé, actions de notification, achat en sandbox.

## 9. Risques

| Risque | Parade |
|---|---|
| Révision App Store lente en janvier | Soumissions le 5 (Mac) et le 12 (iPhone), marge de 3 jours |
| Règle 5.1.3 (santé dans iCloud) | Rien d'issu de Santé n'est synchronisé ; le mentionner dans les notes de révision |
| `AppTransaction` en achat universel | Vérifié en phase 2 ; plan B par drapeau iCloud |
| Schéma CloudKit figé en production | Schéma relu avant le passage en production (phase 4) ; seuls des ajouts restent possibles ensuite |
| Perte de données à la migration | Sauvegarde automatique avant premier envoi ; le JSON local reste la référence |
| Délai trop court | Liste de coupes ci-dessus |
